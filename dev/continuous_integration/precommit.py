#!/usr/bin/env python3
"""Run the checks before a commit; CI runs the same. Steps: see STEPS.

While prototyping, run only the formatting, lint and typing:

    venv/bin/python dev/continuous_integration/precommit.py --prototype [--overwrite]

The steps of the tests come with the tests, once the game works (the
guidelines, section 1); the translations are checked from the start (the step
translations), so that a text changed in the code or the data is caught.
"""

import argparse
import concurrent.futures
import os
import pathlib
import re
import io
import subprocess
import sys
import threading
import time
from typing import Callable, Dict, List, Optional, Tuple, Union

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
    ".mid",
    ".mp3",
    ".glb",
    ".blend",
    ".ttf",
    ".otf",
    ".dll",
    ".so",
    ".dylib",
}


# At most this many programs at once, whichever steps and shards start them
# (set from --jobs in main): the steps run side by side, and some of them
# fan out again, so the cores are shared here, not per step.
_SLOTS = threading.BoundedSemaphore(os.cpu_count() or 2)


class _StepOutput(io.TextIOBase):
    """Stdout for the steps run side by side: what a step prints is kept, per
    thread, and printed in one piece when the step is done."""

    def __init__(self, real: io.TextIOBase) -> None:
        self.real = real
        self.local = threading.local()

    def write(self, text: str) -> int:
        buffer: Optional[io.StringIO] = getattr(self.local, "buffer", None)
        return (buffer or self.real).write(text)

    def flush(self) -> None:
        if getattr(self.local, "buffer", None) is None:
            self.real.flush()


def without_camera(cmd: List[str]) -> List[str]:
    """No check may open the camera: the Vision autoload does even headless, unless
    it is told not to. Whatever command starts Godot is told so here."""
    if "--headless" not in cmd or "--import" in cmd or "--no-camera" in cmd:
        return cmd
    return [*cmd, *([] if "--" in cmd else ["--"]), "--no-camera"]


# The exit code of a program cut off for taking too long, as of `timeout`.
TIMED_OUT = 124


def run(cmd: List[str], timeout: float = 1800.0) -> Tuple[int, str]:
    cmd = without_camera(cmd)
    with _SLOTS:
        try:
            completed = subprocess.run(
                cmd,
                cwd=REPO_ROOT,
                stdout=subprocess.PIPE,
                stderr=subprocess.STDOUT,
                text=True,
                timeout=timeout,
            )
        except subprocess.TimeoutExpired as error:
            # What the program said so far tells a run that hung from one that
            # was only slow. (It comes as bytes, even with text=True.)
            so_far: Union[str, bytes, None] = error.stdout
            if isinstance(so_far, bytes):
                so_far = so_far.decode("utf-8", errors="replace")
            return TIMED_OUT, (
                f"{so_far or ''}\nCUT OFF after {timeout:.0f} s, so not confirmed: {' '.join(cmd)}"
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
    ok = run_and_show([sys.executable, "-m", "gdtoolkit.linter", *GDSCRIPT_DIRECTORIES])
    return world_setups() and ok


_FUNC_RE = re.compile(r"^\s*(?:static\s+)?func\s+(\w+)")
_BEGIN_RE = re.compile(r"\b(\w+)\.begin\(\)")
_DONE_RE = re.compile(r"\b(\w+)\.runner\.done\[.*\]\s*=(?!=)")
_CLEAR_RE = re.compile(r"\b(\w+)\.talk\.queue\.clear\(\)")


def world_setups() -> bool:
    """A test that marks missions done after World.begin() clears the talk.

    begin() offers the first story (the tutorial starts by itself); marked done
    afterwards, the offer still waits, and once taken a mission runs done.
    test_oki broke so ("a mission done and running (the_first_stroke)") only
    15 s into its bot run. Read from the scripts alone: in each function, a
    world that was begun (by `w.begin()`, or made by a function of the same
    script that begins it) and then gets `w.runner.done[...] = ` must have
    `w.talk.queue.clear()` after the last such line. The invariant "an offer of
    a mission done" (dev/rules/invariants.gd) catches the rest at run time.
    """
    ok = True
    for script in sorted((REPO_ROOT / "dev").rglob("*.gd")):
        lines = script.read_text(encoding="utf-8").splitlines()
        functions: List[Tuple[str, int, int]] = []
        starts = [(k, m.group(1)) for k, line in enumerate(lines) if (m := _FUNC_RE.match(line))]
        for n, (start, name) in enumerate(starts):
            end = starts[n + 1][0] if n + 1 < len(starts) else len(lines)
            functions.append((name, start, end))
        # The functions that begin a world and return it (`_world()`).
        beginners = {
            name
            for name, start, end in functions
            if any(_BEGIN_RE.search(line) for line in lines[start:end])
            and any(line.strip().startswith("return ") for line in lines[start:end])
        }
        made_by = (
            re.compile(r"\b(\w+)\s*:?=\s*(?:" + "|".join(beginners) + r")\(") if beginners else None
        )
        for name, start, end in functions:
            begun: Dict[str, int] = {}
            last_done: Dict[str, int] = {}
            last_clear: Dict[str, int] = {}
            for k in range(start, end):
                line = lines[k].split("#", 1)[0]
                for m in _BEGIN_RE.finditer(line):
                    begun.setdefault(m.group(1), k)
                if made_by is not None:
                    for m in made_by.finditer(line):
                        begun.setdefault(m.group(1), k)
                for m in _DONE_RE.finditer(line):
                    if m.group(1) in begun and begun[m.group(1)] <= k:
                        last_done[m.group(1)] = k
                for m in _CLEAR_RE.finditer(line):
                    last_clear[m.group(1)] = k
            for world, k in last_done.items():
                if last_clear.get(world, -1) < k:
                    print(
                        f"{script.relative_to(REPO_ROOT)}:{k + 1}: {name}() marks missions done "
                        f"after {world}.begin(), which offered the first story: clear "
                        f"{world}.talk.queue and {world}.conversation after it, or set up "
                        f"before begin()",
                        file=sys.stderr,
                    )
                    ok = False
    return ok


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


def vision(args: argparse.Namespace) -> bool:
    # The meter of the strokes, jumps and banks on made-up heads and hands
    # (tests/BeADolphin.Tests): the camera is never opened.
    return run_and_show(["dotnet", "run", "--project", "tests/BeADolphin.Tests", "--nologo"])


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

    def one(scene: pathlib.Path) -> Tuple[str, bool, str]:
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
        return scene.as_posix(), not godot_failed(code, output), output

    return _parallel(one, scenes, args.jobs)


def coast(args: argparse.Namespace) -> bool:
    # Mira swims at the coasts of every region in many ways, and straight at
    # the thinnest land, and never goes onto the land, through it, nor gets
    # stuck: she slides along them. Nor does any creature, however it is pushed.
    ok = True
    for script in ["dev/rules/test_coast.gd", "dev/rules/test_ashore.gd"]:
        ok &= run_and_show([args.godot, "--headless", "--path", ".", "--script", script])
    return ok


def coast_holes(args: argparse.Namespace) -> bool:
    # The coasts as the rules hold them (the land image) have no hole where the
    # coast as drawn has land, the rings never cross, every place is at sea:
    # from the map alone, without swimming.
    return run_and_show(
        [args.godot, "--headless", "--path", ".", "--script", "dev/rules/test_coast_holes.gd"]
    )


def _shards(args: argparse.Namespace, script: str, shards: int) -> List[Tuple[str, bool, str]]:
    """The rule test in shards side by side (`-- --shard=i/n`, i from 0): a
    name, whether it passed and the output of each, in order."""

    def one(shard: int) -> Tuple[str, bool, str]:
        code, output = run(
            [
                args.godot,
                "--headless",
                "--path",
                ".",
                "--script",
                script,
                "--",
                f"--shard={shard}/{shards}",
            ]
        )
        return f"{script}, shard {shard}/{shards}", not godot_failed(code, output), output

    with concurrent.futures.ThreadPoolExecutor(max_workers=shards) as executor:
        return list(executor.map(one, range(shards)))


def _report_shards(results: List[Tuple[str, bool, str]]) -> bool:
    ok = True
    for name, passed, output in results:
        print(f"{'PASS' if passed else 'FAIL'} {name}", flush=True)
        if not passed:
            print(output)
            ok = False
    return ok


# The slow rule tests run in shards side by side: each takes the cores' time
# of ten to twenty minutes in one piece, and over half an hour while all the
# other steps share the cores (six, with two threads each), past the timeout.
GUARD_AND_TAG_SHARDS = 3
CAVES_SHARDS = 3


def guard_and_tag(args: argparse.Namespace) -> bool:
    # At every place a mission guards or plays tag, a scripted Mira against the
    # rule alone (no bot, no mission): every shark is chased off in time, she
    # tags at least once, nobody grinds along the coast.
    return _report_shards(_shards(args, "dev/rules/test_guard_and_tag.gd", GUARD_AND_TAG_SHARDS))


def shy(args: argparse.Namespace) -> bool:
    # Oki the octopus hides from a dolphin rushing in and gives its errand to
    # one gliding in, and the bot finishes it.
    return run_and_show(
        [args.godot, "--headless", "--path", ".", "--script", "dev/rules/test_oki.gd"]
    )


_TOUCHING_RE = re.compile(r"touching a wall in (\d+) of (\d+) frames")

# As TOUCHING_AT_MOST in dev/rules/test_caves.gd, which checks it unsharded.
CAVES_TOUCHING_AT_MOST = 0.3


def caves(args: argparse.Namespace) -> bool:
    # Every cave can be found through and swum out of on one breath, its walls
    # are never passed, and Mira swims under the arches, not through them.
    # The players who steer anyhow touch a wall less than a third of the time
    # over all the caves: summed over the shards.
    results = _shards(args, "dev/rules/test_caves.gd", CAVES_SHARDS)
    ok = _report_shards(results)
    touching = 0
    frames = 0
    for name, _, output in results:
        found = _TOUCHING_RE.search(output)
        if found is None:
            print(f"{name}: no count of the frames touching a wall")
            return False
        touching += int(found.group(1))
        frames += int(found.group(2))
    share = touching / max(1, frames)
    print(f"steering anyhow, touching a wall {share * 100:.0f} % of the time")
    if share >= CAVES_TOUCHING_AT_MOST:
        print("FAIL: the players touch the walls too often")
        ok = False
    return ok


def boats(args: argparse.Namespace) -> bool:
    # Every boat goes round its route; one under way that hits Mira sends her
    # to the veterinarian, one at rest or leapt over does not; the bot keeps
    # out of their way.
    return run_and_show(
        [args.godot, "--headless", "--path", ".", "--script", "dev/rules/test_boats.gd"]
    )


def answers(args: argparse.Namespace) -> bool:
    # A hand held up for five seconds gives the answer on its own side.
    return run_and_show(
        [args.godot, "--headless", "--path", ".", "--script", "dev/rules/test_answers.gd"]
    )


def close_catch(args: argparse.Namespace) -> bool:
    # A fish is caught by coming close, without a superman.
    return run_and_show(
        [args.godot, "--headless", "--path", ".", "--script", "dev/rules/test_close_catch.gd"]
    )


def next_up(args: argparse.Namespace) -> bool:
    # With no mission running, the screen leads to whoever has something for
    # Mira, or to the fish.
    return run_and_show(
        [args.godot, "--headless", "--path", ".", "--script", "dev/rules/test_next_up.gd"]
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


def sounds(args: argparse.Namespace) -> bool:
    # Every sound file the code names exists, every song is in a mood, every
    # event the rules raise has an effect or is silent on purpose, and the
    # beds and the music follow the place, the time and the weather.
    return run_and_show(
        [args.godot, "--headless", "--path", ".", "--script", "dev/rules/test_sounds.gd"]
    )


def loading(args: argparse.Namespace) -> bool:
    # The loading screen shrinks when its frames are dear, the dolphin's pictures
    # run on without a jump, the land kept on the disk comes back, Esc twice ends.
    return run_and_show(
        [args.godot, "--headless", "--path", ".", "--script", "dev/rules/test_loading.gd"]
    )


def fish(args: argparse.Namespace) -> bool:
    # A hunt leads to fish that can be caught, wherever it starts.
    return run_and_show(
        [args.godot, "--headless", "--path", ".", "--script", "dev/rules/test_fish_grounds.gd"]
    )


def translations(args: argparse.Namespace) -> bool:
    # The template of the texts is what the code and the data say, every .po
    # parses, is merged and keeps the placeholders and the plural forms
    # (translations.py check: COMPLETE_LOCALES holds a language to being
    # complete); the game loads every .po, reads its plurals as gettext does,
    # and its fonts draw every character (test_translations.gd); every text
    # of the template, in every language, is seen whole in the boxes it is
    # drawn in (test_text_fit.gd, by TextFit, by which the Hud draws).
    ok = run_and_show([sys.executable, "dev/translations/translations.py", "check"])
    for script in ["dev/rules/test_translations.gd", "dev/rules/test_text_fit.gd"]:
        code, output = run([args.godot, "--headless", "--path", ".", "--script", script])
        if godot_failed(code, output):
            print(output)
            ok = False
    return ok


# The systems of TODO.md (closer to GTA2), each with its rule test: they
# react to each other, set off chains, keep scores and lay things to find.
SYSTEM_TESTS = [
    "dev/rules/test_reactions.gd",
    "dev/rules/test_chains.gd",
    "dev/rules/test_activities.gd",
    "dev/rules/test_finds.gd",
    "dev/rules/test_traffic.gd",
    "dev/rules/test_divers.gd",
    "dev/rules/test_groups.gd",
    "dev/rules/test_together.gd",
    "dev/rules/test_night_and_boosts.gd",
]


def systems(args: argparse.Namespace) -> bool:
    ok = True
    for script in SYSTEM_TESTS:
        ok &= run_and_show([args.godot, "--headless", "--path", ".", "--script", script])
    return ok


# The regions for the check of the stairs, in groups of about the same time.
STAIRS_REGIONS = ["losinj", "dubrovnik,sibenik,vis", "istria,kornati,korcula"]


def stairs(args: argparse.Namespace) -> bool:
    # All the stairs down into the water stand on the shore (some seconds).
    known = {path.name for path in (REPO_ROOT / "data" / "regions").iterdir() if path.is_dir()}
    if set(",".join(STAIRS_REGIONS).split(",")) != known:
        print(f"STAIRS_REGIONS are not the regions of data/regions: {sorted(known)}")
        return False

    def one(regions: str) -> Tuple[str, bool, str]:
        script = "dev/rules/test_stairs.gd"
        code, output = run(
            [args.godot, "--headless", "--path", ".", "--script", script, "--"]
            + [f"--region={regions}"]
        )
        return f"stairs of {regions}", code == 0 and "SCRIPT ERROR" not in output, output

    return _parallel(one, STAIRS_REGIONS, len(STAIRS_REGIONS))


def players(args: argparse.Namespace) -> bool:
    # The sessions (saved, opened, changed, deleted; the second dolphin), the
    # camera panel, which never covers a dolphin, and the two players' own
    # game (the race, the mission together, the edge of the region).
    ok = True
    for script in [
        "dev/rules/test_sessions.gd",
        "dev/rules/test_panel_place.gd",
        "dev/rules/test_two_players.gd",
    ]:
        ok &= run_and_show([args.godot, "--headless", "--path", ".", "--script", script])
    return ok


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


def homes(args: argparse.Namespace) -> bool:
    # Who a mission hid goes home after it; who it led to stay lives there.
    return run_and_show(
        [args.godot, "--headless", "--path", ".", "--script", "dev/rules/test_homes.gd"]
    )


def invariants(args: argparse.Namespace) -> bool:
    # The invariants every bot and fuzz run checks at each step
    # (dev/rules/invariants.gd) hold over random play in every region, and
    # flag each rule broken on purpose (no bot).
    return run_and_show(
        [args.godot, "--headless", "--path", ".", "--script", "dev/rules/test_invariants.gd"]
    )


def checker_mutations(args: argparse.Namespace) -> bool:
    # The static checker flags the map broken the ways it once was.
    return run_and_show(
        [args.godot, "--headless", "--path", ".", "--script", "dev/missions/test_checker.gd"]
    )


def mission_check(args: argparse.Namespace) -> bool:
    # The static checker of the missions (minutes): references, ways by water,
    # widths, the time estimate, the chain; in shards side by side (shard n of
    # n: what is of the whole catalog, the chain and the places).
    shards = max(1, args.jobs - 1)

    def one(shard: int) -> Tuple[str, bool, str]:
        code, output = run(
            [
                args.godot,
                "--headless",
                "--path",
                ".",
                "--script",
                "dev/missions/check_missions.gd",
                "--",
                f"--shard={shard}/{shards}",
            ]
        )
        return f"missions checked, shard {shard}/{shards}", not godot_failed(code, output), output

    return _parallel(one, list(range(shards + 1)), shards + 1)


def write_spots(args: argparse.Namespace) -> bool:
    # The whole checker in one run, which writes the spots to fuzz (one spot
    # of each kind at each place, over all the missions).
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
    # offered" after half an hour. The same for the worlds in which the parts
    # of the story begin (the step missions).
    ok = True
    for script, more in [
        ("dev/missions/play_mission.gd", []),
        ("dev/missions/play_missions.gd", [f"--parts={STORY_PARTS}"]),
    ]:
        ok &= run_and_show(
            [
                args.godot,
                "--headless",
                "--path",
                ".",
                "--script",
                script,
                "--",
                "--setup-only",
                *more,
            ]
        )
    return ok


def mission_spots(args: argparse.Namespace) -> bool:
    # Directed fuzzing (minutes): the bot through each risky spot the checker
    # found (dev/missions/fuzz_spots.gd), in shards side by side.
    # (The spots of the missions as they are now: the checker takes seconds.)
    if not write_spots(args):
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


# The story is played in this many independent parts side by side (about eight
# story missions each): the whole of it is over ten hours of the game, for
# which one program took far longer than any timeout, on one core of twelve.
STORY_PARTS = 10
# A part stops by itself after 9000 s of the game, or 12,400 s for the bot with
# few strokes (play_missions.gd, LONGEST_CHAPTER): up to 186,000 steps, at about
# 0.04 s each on a slow, busy computer, and 0.12 s on 2026-12-30.
STORY_PART_TIMEOUT = 6 * 3600.0


def missions(args: argparse.Namespace) -> bool:
    # A bot plays every story mission, with the errands between, for each pace
    # of supermans (DESIGN.md, section 16); and both ways through the choices
    # (MISSIONS.md: it answers always the first, or always the second). In
    # parts, each from a built world on to the first mission of the next part
    # (play_missions.gd says what a part does not see).
    # The runs with every errand (--every) are not here yet: the bot does not
    # finish all the errands in time (see dev/missions/play_missions.gd).
    paths = [("few", "first"), ("typical", "first"), ("many", "first"), ("typical", "second")]
    # (Path by path: the first ones to fail show soon.)
    runs = [(pace, choices, part) for pace, choices in paths for part in range(STORY_PARTS)]

    def one(run_args: Tuple[str, str, int]) -> Tuple[str, bool, str]:
        pace, choices, part = run_args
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
                f"--part={part}/{STORY_PARTS}",
            ],
            STORY_PART_TIMEOUT,
        )
        name = f"missions, pace {pace}, choices {choices}, part {part}/{STORY_PARTS}"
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
    "vision": vision,
    "import": godot_import,
    "check_scripts": check_scripts,
    "smoke_scenes": smoke_scenes,
    "coast": coast,
    "coast_holes": coast_holes,
    "stairs": stairs,
    "guard_and_tag": guard_and_tag,
    "shy": shy,
    "caves": caves,
    "boats": boats,
    "answers": answers,
    "close_catch": close_catch,
    "next_up": next_up,
    "weather": weather,
    "harbour": harbour,
    "sounds": sounds,
    "loading": loading,
    "fish": fish,
    "translations": translations,
    "systems": systems,
    "players": players,
    "castaway": castaway,
    "homes": homes,
    "invariants": invariants,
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
    "vision",
    "check_scripts",
    "stairs",
    "translations",
    "checker_mutations",
    "mission_check",
    "mission_setups",
]

# The steps which --overwrite fixes; every other step only checks.
OVERWRITABLE = {"format"}

# These run first, one after the other, and stop the run at the first failure:
# a typo fails in seconds. Every step after them runs side by side.
GATES = ["format", "lint", "lfs", "assets", "build", "import", "check_scripts"]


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
    global _SLOTS
    _SLOTS = threading.BoundedSemaphore(max(1, args.jobs))
    selected = args.select or (PROTOTYPE_STEPS if args.prototype else list(STEPS))
    # Always in the order of STEPS, whatever the order on the command line.
    names = [s for s in STEPS if s in selected and s not in args.skip]
    for name in [s for s in names if s in GATES]:
        print(f"=== {name}", flush=True)
        if not STEPS[name](args):
            fix = " Run again with --overwrite to fix it." if name in OVERWRITABLE else ""
            print(f"The step {name} failed.{fix}", file=sys.stderr)
            return 1
    rest = [s for s in names if s not in GATES]
    if not rest:
        return 0
    output = _StepOutput(sys.stdout)
    sys.stdout = output

    def one(name: str) -> Tuple[str, bool, str]:
        output.local.buffer = io.StringIO()
        started = time.monotonic()
        try:
            passed = STEPS[name](args)
        except Exception as error:  # (A timeout, say: the other steps go on.)
            print(f"{type(error).__name__}: {error}")
            passed = False
        text = output.local.buffer.getvalue()
        output.local.buffer = None
        return f"{name} ({time.monotonic() - started:.0f} s)", passed, text

    failed = []
    # (A thread per step: they wait for a slot only to start a program.)
    with concurrent.futures.ThreadPoolExecutor(max_workers=len(rest)) as executor:
        for done in concurrent.futures.as_completed(
            {executor.submit(one, name): name for name in rest}
        ):
            label, passed, text = done.result()
            print(f"=== {label}: {'PASS' if passed else 'FAIL'}", flush=True)
            if not passed:
                print(text, flush=True)
                failed.append(label)
    sys.stdout = output.real
    for label in failed:
        print(f"The step {label} failed.", file=sys.stderr)
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
