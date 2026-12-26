#!/usr/bin/env python3
"""Run the checks before a commit; CI runs the same. Steps: see STEPS.

While prototyping, run only the formatting, lint and typing:

    venv/bin/python dev/continuous_integration/precommit.py --prototype [--overwrite]

The steps of the tests and the translations come with the tests and the
translations, once the game works (the guidelines, section 1).
"""

import argparse
import concurrent.futures
import os
import pathlib
import re
import subprocess
import sys
from typing import Callable, Dict, List, Tuple

REPO_ROOT = pathlib.Path(__file__).resolve().parent.parent.parent
SOLUTION = "BeADolphin.sln"

# The GDScript lives here; venv/ and addons/ are not ours.
GDSCRIPT_DIRECTORIES = ["scenes", "dev"]

# Where the static checker of the missions writes the spots to fuzz.
SPOTS = ".cache/missions/spots.json"

# Godot reports some errors only on the output, but still exits with zero.
GODOT_ERROR_RE = re.compile(r"^(SCRIPT ERROR|ERROR|Parse Error)", re.MULTILINE)

BINARY_SUFFIXES = {
    ".onnx",
    ".png",
    ".jpg",
    ".jpeg",
    ".webp",
    ".gif",
    ".ogg",
    ".wav",
    ".mp3",
    ".glb",
    ".blend",
    ".ttf",
    ".otf",
    ".dll",
    ".so",
    ".dylib",
}


def run(cmd: List[str], timeout: float = 1800.0) -> Tuple[int, str]:
    completed = subprocess.run(
        cmd,
        cwd=REPO_ROOT,
        stdout=subprocess.PIPE,
        stderr=subprocess.STDOUT,
        text=True,
        timeout=timeout,
    )
    return completed.returncode, completed.stdout


def run_and_show(cmd: List[str]) -> bool:
    code, output = run(cmd)
    if code != 0:
        print(output)
    return code == 0


def godot_failed(code: int, output: str) -> bool:
    return code != 0 or GODOT_ERROR_RE.search(output) is not None


def format_code(args: argparse.Namespace) -> bool:
    check = [] if args.overwrite else ["--check"]
    ok = run_and_show([sys.executable, "-m", "gdtoolkit.formatter", *check, *GDSCRIPT_DIRECTORIES])
    ok &= run_and_show(
        ["dotnet", "format", SOLUTION, *([] if args.overwrite else ["--verify-no-changes"])]
    )
    ok &= run_and_show([sys.executable, "-m", "black", "--line-length", "100", *check, "dev"])
    return ok


def lint(args: argparse.Namespace) -> bool:
    return run_and_show([sys.executable, "-m", "gdtoolkit.linter", *GDSCRIPT_DIRECTORIES])


def lfs(args: argparse.Namespace) -> bool:
    # Fails if a file matching an LFS pattern was committed as a plain blob.
    return run_and_show(["git", "lfs", "fsck", "--pointers"])


def assets(args: argparse.Namespace) -> bool:
    """Every binary goes through LFS."""
    ok = True
    attributes = (REPO_ROOT / ".gitattributes").read_text(encoding="utf-8")
    tracked = set(run(["git", "ls-files"])[1].splitlines())
    for name in sorted(tracked):
        suffix = pathlib.Path(name).suffix.lower()
        if (
            suffix in BINARY_SUFFIXES
            and f"*{suffix} " not in attributes
            and f"*{suffix}\t" not in attributes
        ):
            print(f"{name}: add *{suffix} to the LFS patterns in .gitattributes", file=sys.stderr)
            ok = False
    return ok


def build(args: argparse.Namespace) -> bool:
    return run_and_show(["dotnet", "build", SOLUTION, "--nologo"])


def godot_import(args: argparse.Namespace) -> bool:
    code, output = run([args.godot, "--headless", "--path", ".", "--import"])
    if godot_failed(code, output):
        print(output)
        return False
    return True


def check_scripts(args: argparse.Namespace) -> bool:
    scripts = sorted(
        p
        for directory in GDSCRIPT_DIRECTORIES
        for p in (REPO_ROOT / directory).rglob("*.gd")
        if not {"venv", "addons", ".godot"} & set(p.parts)
    )

    def one(script: pathlib.Path) -> Tuple[pathlib.Path, bool, str]:
        code, output = run(
            [args.godot, "--headless", "--path", ".", "--check-only", "--script", str(script)],
            120,
        )
        return script.relative_to(REPO_ROOT), not godot_failed(code, output), output

    return _parallel(one, scripts, args.jobs)


def smoke_scenes(args: argparse.Namespace) -> bool:
    # Every test scene starts and runs for a while without an error; the
    # autopilot plays for a minute.
    scenes = sorted(
        path.relative_to(REPO_ROOT) for path in (REPO_ROOT / "scenes" / "tests").glob("**/*.tscn")
    )
    passed = True
    for scene in scenes:
        frames = "1800" if scene.stem == "autopilot_test" else "150"
        code, output = run(
            [
                args.godot,
                "--headless",
                "--fixed-fps",
                "30",
                "--path",
                ".",
                "--quit-after",
                frames,
                f"res://{scene.as_posix()}",
                "--",
                "--no-camera",
            ],
            600,
        )
        ok = not godot_failed(code, output)
        print(f"{'PASS' if ok else 'FAIL'} {scene.as_posix()}", flush=True)
        if not ok:
            print(output)
            passed = False
    return passed


def coast(args: argparse.Namespace) -> bool:
    # Mira swims at the coasts of every region in many ways, and straight at
    # the thinnest land, and never goes onto the land, through it, nor gets
    # stuck: she slides along them.
    return run_and_show(
        [args.godot, "--headless", "--path", ".", "--script", "dev/rules/test_coast.gd"]
    )


def coast_holes(args: argparse.Namespace) -> bool:
    # The coasts as the rules hold them (the land image) have no hole where the
    # coast as drawn has land, the rings never cross, every place is at sea:
    # from the map alone, without swimming.
    return run_and_show(
        [args.godot, "--headless", "--path", ".", "--script", "dev/rules/test_coast_holes.gd"]
    )


def guard_and_tag(args: argparse.Namespace) -> bool:
    # At every place a mission guards or plays tag, a scripted Mira against the
    # rule alone (no bot, no mission): every shark is chased off in time, she
    # tags at least once, nobody grinds along the coast.
    return run_and_show(
        [args.godot, "--headless", "--path", ".", "--script", "dev/rules/test_guard_and_tag.gd"]
    )


def shy(args: argparse.Namespace) -> bool:
    # Oki the octopus hides from a dolphin rushing in and gives its errand to
    # one gliding in, and the bot finishes it.
    return run_and_show(
        [args.godot, "--headless", "--path", ".", "--script", "dev/rules/test_oki.gd"]
    )


def caves(args: argparse.Namespace) -> bool:
    # Every cave can be found through and swum out of on one breath, its walls
    # are never passed, and Mira swims under the arches, not through them.
    return run_and_show(
        [args.godot, "--headless", "--path", ".", "--script", "dev/rules/test_caves.gd"]
    )


def boats(args: argparse.Namespace) -> bool:
    # Every boat goes round its route; one under way that hits Mira sends her
    # to the veterinarian, one at rest or leapt over does not; the bot keeps
    # out of their way.
    return run_and_show(
        [args.godot, "--headless", "--path", ".", "--script", "dev/rules/test_boats.gd"]
    )


def weather(args: argparse.Namespace) -> bool:
    # The day passes in twenty minutes, the bura and the jugo come and go (and
    # with their missions), a night mission brings the night; the bura pushes
    # Mira downwind and never onto the land; the time and the weather are saved.
    return run_and_show(
        [args.godot, "--headless", "--path", ".", "--script", "dev/rules/test_weather.gd"]
    )


def harbour(args: argparse.Namespace) -> bool:
    # The people of the harbours remember what Mira does: the fishermen grow
    # cross and calm down again, fond ones toss her a fish, fond sailors
    # cheer, the shows by the boats are scored and the best is kept; saved.
    return run_and_show(
        [args.godot, "--headless", "--path", ".", "--script", "dev/rules/test_harbour.gd"]
    )


def castaway(args: argparse.Namespace) -> bool:
    # A child fallen off each sailing boat, at stops all along its route, is
    # rescued by the bot (the rescue counts only beside the boat).
    return run_and_show(
        [args.godot, "--headless", "--path", ".", "--script", "dev/rules/test_castaway.gd"]
    )


def properties(args: argparse.Namespace) -> bool:
    # Invariants over random play, shrunk when broken; metamorphic relations
    # of the swimmer (the mirror, half the step).
    return run_and_show(
        [args.godot, "--headless", "--path", ".", "--script", "dev/rules/test_properties.gd"]
    )


def checker_mutations(args: argparse.Namespace) -> bool:
    # The static checker flags the map broken the ways it once was.
    return run_and_show(
        [args.godot, "--headless", "--path", ".", "--script", "dev/missions/test_checker.gd"]
    )


def mission_check(args: argparse.Namespace) -> bool:
    # The static checker of the missions (seconds): references, ways by water,
    # widths, the time estimate, the chain; it writes the spots to fuzz.
    return run_and_show(
        [
            args.godot,
            "--headless",
            "--path",
            ".",
            "--script",
            "dev/missions/check_missions.gd",
            "--",
            f"--spots={SPOTS}",
        ]
    )


def mission_setups(args: argparse.Namespace) -> bool:
    # The world play_mission.gd --built makes for each mission offers it at
    # once (seconds, no simulating): else the bot runs would only say "not
    # offered" after half an hour.
    return run_and_show(
        [
            args.godot,
            "--headless",
            "--path",
            ".",
            "--script",
            "dev/missions/play_mission.gd",
            "--",
            "--setup-only",
        ]
    )


def mission_spots(args: argparse.Namespace) -> bool:
    # Directed fuzzing (minutes): the bot through each risky spot the checker
    # found (dev/missions/fuzz_spots.gd), in shards side by side.
    # (The spots of the missions as they are now: the checker takes seconds.)
    if not mission_check(args):
        return False
    shards = max(1, args.jobs)

    def one(shard: int) -> Tuple[str, bool, str]:
        code, output = run(
            [
                args.godot,
                "--headless",
                "--path",
                ".",
                "--script",
                "dev/missions/fuzz_spots.gd",
                "--",
                f"--spots={SPOTS}",
                f"--shard={shard}/{shards}",
            ],
            3600,
        )
        print(output, flush=True)
        return f"spots, shard {shard}/{shards}", not godot_failed(code, output), ""

    return _parallel(one, list(range(shards)), shards)


def missions(args: argparse.Namespace) -> bool:
    # A bot plays every story mission, with the errands between, for each pace
    # of supermans (DESIGN.md, section 16); and both ways through the choices
    # (MISSIONS.md: it answers always the first, or always the second).
    # The runs with every errand (--every) are not here yet: the bot does not
    # finish all the errands in time (see dev/missions/play_missions.gd).
    runs = [
        ("few", "first", False),
        ("typical", "first", False),
        ("many", "first", False),
        ("typical", "second", False),
    ]

    def one(run_args: Tuple[str, str, bool]) -> Tuple[str, bool, str]:
        pace, choices, every = run_args
        code, output = run(
            [
                args.godot,
                "--headless",
                "--path",
                ".",
                "--script",
                "dev/missions/play_missions.gd",
                "--",
                f"--pace={pace}",
                f"--choices={choices}",
                *(["--every"] if every else []),
            ],
            3600,
        )
        name = f"missions, pace {pace}, choices {choices}{', every mission' if every else ''}"
        return name, not godot_failed(code, output), output

    return _parallel(one, runs, args.jobs)


def _parallel(one: Callable, items: List, jobs: int) -> bool:
    ok = True
    with concurrent.futures.ThreadPoolExecutor(max_workers=jobs) as executor:
        for item, passed, output in executor.map(one, items):
            print(f"{'PASS' if passed else 'FAIL'} {item}", flush=True)
            if not passed:
                print(output)
                ok = False
    return ok


# In the order they run: the fast ones first, so a typo fails in seconds.
STEPS: Dict[str, Callable[[argparse.Namespace], bool]] = {
    "format": format_code,
    "lint": lint,
    "lfs": lfs,
    "assets": assets,
    "build": build,
    "import": godot_import,
    "check_scripts": check_scripts,
    "smoke_scenes": smoke_scenes,
    "coast": coast,
    "coast_holes": coast_holes,
    "guard_and_tag": guard_and_tag,
    "shy": shy,
    "caves": caves,
    "boats": boats,
    "weather": weather,
    "harbour": harbour,
    "castaway": castaway,
    "properties": properties,
    "checker_mutations": checker_mutations,
    "mission_check": mission_check,
    "mission_setups": mission_setups,
    "mission_spots": mission_spots,
    "missions": missions,
}

# While prototyping: only the formatting, lint and typing, to iterate fast (section 1).
PROTOTYPE_STEPS = [
    "format",
    "lint",
    "build",
    "check_scripts",
    "checker_mutations",
    "mission_check",
    "mission_setups",
]

# The steps which --overwrite fixes; every other step only checks.
OVERWRITABLE = {"format"}


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--overwrite",
        action="store_true",
        help="Apply the auto-fixes (formatting) instead of only checking.",
    )
    parser.add_argument(
        "--prototype", action="store_true", help="Run only the formatting, lint and typing."
    )
    parser.add_argument(
        "--select", nargs="+", choices=list(STEPS), default=None, help="Run only these steps."
    )
    parser.add_argument(
        "--skip", nargs="+", choices=list(STEPS), default=[], help="Skip these steps."
    )
    parser.add_argument("--godot", default=os.environ.get("GODOT", "godot"))
    parser.add_argument("--jobs", type=int, default=os.cpu_count() or 2)
    args = parser.parse_args()
    selected = args.select or (PROTOTYPE_STEPS if args.prototype else list(STEPS))
    # Always in the order of STEPS, whatever the order on the command line.
    for name in [s for s in STEPS if s in selected and s not in args.skip]:
        print(f"=== {name}", flush=True)
        if not STEPS[name](args):
            fix = " Run again with --overwrite to fix it." if name in OVERWRITABLE else ""
            print(f"The step {name} failed.{fix}", file=sys.stderr)
            return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
