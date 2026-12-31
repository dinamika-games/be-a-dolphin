#!/usr/bin/env python3
"""Check everything before a commit, in under a minute; CI runs the same.

    venv/bin/python dev/continuous_integration/precommit.py [--overwrite] [--only <words>]

It checks the formatting and the lint, the LFS pointers, the texts, the C# and
the tests of the vision, runs a few scenes, and runs what is in TESTS (the rule
tests with the mini-bots, the checker of the missions, the loading of every
script and scene). It builds the C# before, if any of it has changed, and has
Godot import the project, if an asset or the name of a class has. The rule tests
share a few programs (dev/fast/host.gd), which take the next test when they are
done with one: starting Godot takes longer than most tests.

What depends on a file alone (its formatting, its lint) is not checked again
until the file changes: .cache/rules/passed.json holds what passed, never what
failed. After a change of the C#, of an asset or of a coast, and the first time,
more is to be done: give it --limit 300 then.

A test passes only when it got to its end with no failure and no script error.
Whatever has not finished at the time limit (--limit) is cut off and reported as
NOT FINISHED, and fails the run. The exit code is 1 if anything failed.
"""

import argparse
import hashlib
import json
import os
import pathlib
import re
import shutil
import signal
import subprocess
import sys
import tempfile
import threading
import time
from typing import Callable, Dict, List, NamedTuple, Optional, Set, Tuple

REPO_ROOT = pathlib.Path(__file__).resolve().parent.parent.parent
CACHE = REPO_ROOT / ".cache" / "rules"
TIMES = CACHE / "fast_times.json"
FAILED = CACHE / "failed"
BUILT = CACHE / "fast_built.json"
CLASSES = REPO_ROOT / ".godot/global_script_class_cache.cfg"
PASSED = CACHE / "passed.json"
SOLUTION = "BeADolphin.sln"
# The GDScript lives here; venv/ and addons/ are not ours.
GDSCRIPT_DIRECTORIES = ["scenes", "dev"]
# Files of GDScript formatted or linted by one program.
CHUNK = 40
# These scenes are really run and drawn for some frames (a scene of Lošinj takes
# the computer two minutes at 800 MHz: every scene is loaded in test_scripts.gd).
SMOKE_SCENES = [
    "scenes/tests/start_test/start_test.tscn",
    "scenes/tests/sea_test/korcula_badija_test.tscn",
]
SMOKE_FRAMES = 30
HOST = "dev/fast/host.gd"
GAME_DLL = REPO_ROOT / ".godot/mono/temp/bin/Debug/BeADolphin.dll"
VISION_DLL = REPO_ROOT / "tests/BeADolphin.Tests/bin/Debug/net8.0/BeADolphin.Tests.dll"

# Godot says some errors only in its output.
# (Not the one the editor says of itself, importing with a new home folder.)
GODOT_ERROR_RE = re.compile(
    r"^(SCRIPT ERROR|ERROR(?!: EditorSettings not instantiated yet)|Parse Error)", re.MULTILINE
)
TOUCHING_RE = re.compile(r"touching a wall in (\d+) of (\d+) frames")
# As TOUCHING_AT_MOST in dev/rules/test_caves.gd, which checks it unsharded.
CAVES_TOUCHING_AT_MOST = 0.3
# What is wrong, in the output of a part that failed; and what only adds to it.
WRONG_RE = re.compile(r"^\s*(SCRIPT ERROR|ERROR|Parse Error|FAIL|\(cut off|\(Godot ended)")
DETAIL_RE = re.compile(r"^\s*(warning:|ERROR:|at:|GDScript|\[\d+\])")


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


def rule_tests() -> List[str]:
    """Every line for the host: a script, and its arguments."""
    lines: List[str] = []
    for path in sorted((REPO_ROOT / "dev" / "rules").glob("test_*.gd")):
        name = path.relative_to(REPO_ROOT).as_posix()
        shards = SHARDS.get(path.stem, 1)
        lines += [name + (f" --shard={k}/{shards}" if shards > 1 else "") for k in range(shards)]
    # The static checker, in one piece: what it needs of the regions takes three
    # seconds to make in each program.
    return lines + ["dev/missions/check_missions.gd", "dev/missions/test_checker.gd"]


# Those cut into parts which run side by side (`--shard=i/n`).
SHARDS: Dict[str, int] = {
    "test_boats": 2,
    "test_caves": 9,
    "test_castaway": 3,
    "test_coast_holes": 2,
    "test_mini_bots": 3,
    "test_text_fit": 3,
}


def what_is_wrong(output: str) -> str:
    """The lines that say what failed, each below what it is about (a mission)."""
    result: List[str] = []
    about = ""
    before = ""
    for line in output.split("\n"):
        if WRONG_RE.match(line):
            if about:
                result.append(about)
                about = ""
            result.append(line)
        elif WRONG_RE.match(before) and line.strip().startswith("at: "):
            result.append(line)  # (Godot says there in which file and line.)
        elif line.strip() and not DETAIL_RE.match(line):
            about = line
        before = line
    return "\n".join(result) if result else output.strip()[-6000:]


class Outcome(NamedTuple):
    name: str
    verdict: str  # PASS, FAIL or NOT FINISHED
    seconds: float
    output: str


class Run:
    """The outcomes so far, and the programs to stop at the time limit."""

    def __init__(self, limit: float, jobs: int) -> None:
        self.started = time.monotonic()
        self.limit = limit
        self.jobs = jobs
        self.lock = threading.Lock()
        self.outcomes: List[Outcome] = []
        self.programs: List[subprocess.Popen] = []
        self.queue: List[str] = []
        self.loaded: List[str] = []
        self.data = tempfile.mkdtemp(prefix="be_a_dolphin_fast_")

    def left(self) -> float:
        return self.limit - (time.monotonic() - self.started)

    def is_over(self) -> bool:
        return self.left() <= 0.0

    def report(self, name: str, verdict: str, seconds: float, output: str = "") -> None:
        with self.lock:
            self.outcomes.append(Outcome(name, verdict, seconds, output))
            print(f"{verdict:12s} {seconds:5.1f} s  {name}", flush=True)
            if verdict != "PASS" and output:
                print("    " + what_is_wrong(output).replace("\n", "\n    "), flush=True)
                FAILED.mkdir(parents=True, exist_ok=True)
                kept = FAILED / (re.sub(r"\W+", "_", name) + ".txt")
                kept.write_text(output, encoding="utf-8")
                print(f"    (all it said: {kept.relative_to(REPO_ROOT)})", flush=True)

    def start(self, cmd: List[str], data: str = "", **more: object) -> subprocess.Popen:
        # The saves and the settings of the tests are not those of the player.
        env = dict(os.environ, XDG_DATA_HOME=data or self.data, DOTNET_CLI_TELEMETRY_OPTOUT="1")
        env["MSBUILDDISABLENODEREUSE"] = "1"
        with self.lock:
            program = subprocess.Popen(
                cmd,
                cwd=REPO_ROOT,
                stdout=subprocess.PIPE,
                stderr=subprocess.STDOUT,
                text=True,
                encoding="utf-8",
                errors="replace",
                env=env,
                start_new_session=True,
                **more,  # type: ignore
            )
            self.programs.append(program)
        return program

    def stop(self) -> None:
        with self.lock:
            for program in self.programs:
                if program.poll() is None:
                    kill(program)

    def next_line(self) -> Optional[str]:
        with self.lock:
            return self.queue.pop(0) if self.queue else None


def kill(program: subprocess.Popen) -> None:
    """Ends a program with all it started (each is in a session of its own)."""
    if hasattr(os, "killpg"):
        os.killpg(program.pid, signal.SIGKILL)
    else:
        program.kill()


def command(run: Run, name: str, cmd: List[str], godot: bool = False, data: str = "") -> bool:
    """A program that is a test by itself."""
    started = time.monotonic()
    program = run.start(cmd, data)
    output, _ = program.communicate()
    failed = program.returncode != 0 or (godot and GODOT_ERROR_RE.search(output) is not None)
    verdict = "FAIL" if failed else "PASS"
    if run.is_over() and program.returncode != 0:
        verdict = "NOT FINISHED"
    run.report(name, verdict, time.monotonic() - started, output)
    return verdict == "PASS"


def distrust(said: List[str], kept: List[str]) -> bool:
    """Whether Godot said an error; then what was kept meanwhile is removed."""
    if GODOT_ERROR_RE.search("".join(said)) is None:
        return False
    for path in kept:
        (REPO_ROOT / path).unlink(missing_ok=True)
    return True


def host(run: Run, godot: str, number: int) -> None:
    """Start a host and give it tests until there are none left."""
    cmd = [godot, "--headless", "--path", ".", "--script", HOST, "--", "--no-camera"]
    cmd.append(f"--first={2 * number}")
    program = run.start(cmd, stdin=subprocess.PIPE)
    assert program.stdout is not None and program.stdin is not None
    running: Optional[str] = None
    has_begun = False
    since = time.monotonic()
    said: List[str] = []
    kept: List[str] = []
    for line in program.stdout:
        if line.startswith("@fast ready"):
            if not has_begun and distrust(said, kept):
                # (Some script does not compile: no test would tell anything.)
                kill(program)
                run.report("the start of a host", "FAIL", time.monotonic() - since, "".join(said))
                break
            has_begun = True
            kept = []
            running = run.next_line()
            since = time.monotonic()
            said = []
            try:
                program.stdin.write((running or "quit") + "\n")
                program.stdin.flush()
            except BrokenPipeError:
                break
        elif line.startswith("@fast end "):
            failures = int(line.split()[2])
            output = "".join(said)
            passed = not distrust(said, kept) and failures == 0
            assert running is not None
            run.report(running, "PASS" if passed else "FAIL", time.monotonic() - since, output)
            running = None
        elif line.startswith("@fast loaded"):
            run.loaded.append(line[len("@fast loaded: ") :].strip())
        elif line.startswith("@fast kept "):
            kept.append(line[len("@fast kept ") :].strip())
        elif not line.startswith("@fast"):
            said.append(line)
    program.wait()
    distrust(said, kept)
    if program.returncode != 0 and not has_begun:
        if not run.is_over() and GODOT_ERROR_RE.search("".join(said)) is None:
            run.report("the start of a host", "FAIL", time.monotonic() - since, "".join(said))
        return
    if running is not None:
        verdict = "NOT FINISHED" if run.is_over() else "FAIL"
        said.append("(cut off)" if run.is_over() else f"(Godot ended: {program.returncode})")
        run.report(running, verdict, time.monotonic() - since, "".join(said))
    elif program.returncode != 0 and not run.is_over():
        run.report("a host of the tests", "FAIL", time.monotonic() - since, "".join(said))


def of_the_sources() -> str:
    """A hash of all the C#."""
    paths = [*REPO_ROOT.glob("*.csproj"), *REPO_ROOT.glob("scenes/**/*.cs")]
    paths += [*REPO_ROOT.glob("tests/*/*.cs"), *REPO_ROOT.glob("tests/*/*.csproj")]
    return hash_of(paths)


def is_stale() -> bool:
    """Whether what was built is not known to be of the C# as it is now.

    (By the content: a file put back as it was before has its old time.)
    """
    if not (GAME_DLL.exists() and VISION_DLL.exists() and BUILT.exists()):
        return True
    built = json.loads(BUILT.read_text(encoding="utf-8"))
    return bool(built != [of_the_sources(), GAME_DLL.stat().st_mtime, VISION_DLL.stat().st_mtime])


def hash_of(paths: List[pathlib.Path]) -> str:
    """A hash of the content of these files and of their names."""
    whole = hashlib.sha256()
    for path in sorted(paths):
        whole.update(path.relative_to(REPO_ROOT).as_posix().encode() + b"\0" + path.read_bytes())
    return whole.hexdigest()


class Passed:
    """What passed before, by the check and a hash of all it depends on."""

    def __init__(self) -> None:
        self.lock = threading.Lock()
        self.before: Dict[str, List[str]] = {}
        if PASSED.exists():
            self.before = json.loads(PASSED.read_text(encoding="utf-8"))
        self.now: Dict[str, Set[str]] = {}

    def has(self, check: str, key: str) -> bool:
        if key not in self.before.get(check, []):
            return False
        self.add(check, key)
        return True

    def add(self, check: str, key: str) -> None:
        with self.lock:
            self.now.setdefault(check, set()).add(key)

    def save(self) -> None:
        # (A check not asked for in this run, by --only, keeps what it had.)
        kept = {**self.before, **{check: sorted(keys) for check, keys in self.now.items()}}
        CACHE.mkdir(parents=True, exist_ok=True)
        new = PASSED.with_suffix(".new")
        new.write_text(json.dumps(kept), encoding="utf-8")
        new.replace(PASSED)


# These Godot reads as they are, without importing them.
NOT_IMPORTED = {".gd", ".uid", ".import", ".tscn", ".tres", ".json", ".cs", ".md", ".py"}


def imported() -> str:
    """A hash of what `godot --import` reads: the assets, and the names of the classes."""
    seen: List[str] = []
    for directory in ["assets", "scenes", "translations", "data", "addons"]:
        for path in sorted((REPO_ROOT / directory).rglob("*")):
            if path.suffix in NOT_IMPORTED:
                continue
            if path.is_file():
                stat = path.stat()
                seen.append(f"{path.relative_to(REPO_ROOT)} {stat.st_size} {stat.st_mtime_ns}")
    for path in gdscript():
        named = re.search(r"^class_name (\w+)", path.read_text(encoding="utf-8"), re.MULTILINE)
        if named is not None:
            seen.append(f"{path.relative_to(REPO_ROOT)} {named.group(1)}")
    if not CLASSES.exists():
        seen.append("never imported")
    return hashlib.sha256("\n".join(seen).encode()).hexdigest()


def gdscript() -> List[pathlib.Path]:
    return sorted(p for d in GDSCRIPT_DIRECTORIES for p in (REPO_ROOT / d).rglob("*.gd"))


# --- The checks of the files ---------------------------------------------------

# A check by itself: its name, and what does it (True if it passed).
Chore = Tuple[str, Callable[[], bool]]


GD_FORMAT = "format of the GDScript"
CS_FORMAT = "format of the C#"


def not_passed(passed: Passed, check: str, config: str) -> List[Tuple[pathlib.Path, str]]:
    """The GDScript changed since it passed the check, each with its key."""
    rules = hash_of(
        [p for p in [REPO_ROOT / config, REPO_ROOT / "dev/requirements.txt"] if p.exists()]
    )
    left: List[Tuple[pathlib.Path, str]] = []
    for path in gdscript():
        key = hashlib.sha256(rules.encode() + path.read_bytes()).hexdigest()
        if not passed.has(check, key):
            left.append((path, key))
    return left


def cs_key() -> str:
    """What the format of the C# depends on."""
    config = REPO_ROOT / ".editorconfig"
    return of_the_sources() + (hash_of([config]) if config.exists() else "")


def file_checks(run: Run, passed: Passed, wanted: Callable[[str], bool]) -> List[Chore]:
    """The formatting, the lint and the rest which needs no engine."""
    chores: List[Chore] = []

    def by_file(check: str, tool: List[str], config: str) -> None:
        """The GDScript changed since it passed, CHUNK files to a program."""
        if not wanted(check):
            return
        left = not_passed(passed, check, config)
        for k in range(0, len(left), CHUNK):
            part = left[k : k + CHUNK]
            name = f"{check} {k // CHUNK}" if len(left) > CHUNK else check

            def one(name: str = name, part: List[Tuple[pathlib.Path, str]] = part) -> bool:
                cmd = [sys.executable, "-m", *tool, *[str(path) for path, _ in part]]
                if not command(run, name, cmd):
                    return False
                for _, key in part:
                    passed.add(check, key)
                return True

            chores.append((name, one))
        if not left:
            run.report(f"{check} (no file changed)", "PASS", 0.0)

    def whole(check: str, key: str, cmd: List[str]) -> None:
        """A program over all its files, not run again while they are the same."""
        if not wanted(check):
            return
        if passed.has(check, key):
            run.report(f"{check} (no file changed)", "PASS", 0.0)
            return

        def one() -> bool:
            ok = command(run, check, cmd)
            if ok:
                passed.add(check, key)
            return ok

        chores.append((check, one))

    by_file(GD_FORMAT, ["gdtoolkit.formatter", "--check"], "gdformatrc")
    by_file("lint of the GDScript", ["gdtoolkit.linter"], "gdlintrc")
    whole(
        CS_FORMAT,
        cs_key(),
        ["dotnet", "format", SOLUTION, "--verify-no-changes", "--no-restore"],
    )
    python = [p for p in (REPO_ROOT / "dev").rglob("*.py")]
    whole(
        "format of the Python",
        hash_of([*python, REPO_ROOT / "dev/requirements.txt"]),
        [sys.executable, "-m", "black", "--line-length", "100", "--check", "dev"],
    )
    if wanted("lfs"):
        chores.append(("lfs", lambda: command(run, "lfs", ["git", "lfs", "fsck", "--pointers"])))
    for name, check in [("assets in LFS", assets), ("set-ups of the worlds", world_setups)]:
        if wanted(name):
            started = time.monotonic()
            wrong = check()
            verdict = "FAIL" if wrong else "PASS"
            run.report(name, verdict, time.monotonic() - started, "FAIL " + "\nFAIL ".join(wrong))
    return chores


def overwrite(passed: Passed) -> bool:
    """Formats everything which is not known to be formatted."""
    cmds = [[sys.executable, "-m", "black", "--line-length", "100", "dev"]]
    left = [str(path) for path, _ in not_passed(passed, GD_FORMAT, "gdformatrc")]
    if left:
        cmds.append([sys.executable, "-m", "gdtoolkit.formatter", *left])
    if not passed.has(CS_FORMAT, cs_key()):
        cmds.append(["dotnet", "format", SOLUTION])
    ok = True
    for cmd in cmds:
        ok &= subprocess.run(cmd, cwd=REPO_ROOT, check=False).returncode == 0
    return ok


def assets() -> List[str]:
    """Every binary goes through LFS."""
    attributes = (REPO_ROOT / ".gitattributes").read_text(encoding="utf-8")
    listed = subprocess.run(
        ["git", "ls-files", "-z"], cwd=REPO_ROOT, stdout=subprocess.PIPE, text=True, check=True
    ).stdout
    wrong: List[str] = []
    for name in sorted(set(listed.split("\0"))):
        suffix = pathlib.Path(name).suffix.lower()
        if (
            suffix in BINARY_SUFFIXES
            and f"*{suffix} " not in attributes
            and f"*{suffix}\t" not in attributes
        ):
            wrong.append(f"{name}: add *{suffix} to the LFS patterns in .gitattributes")
    return wrong


_FUNC_RE = re.compile(r"^\s*(?:static\s+)?func\s+(\w+)")
_BEGIN_RE = re.compile(r"\b(\w+)\.begin\(\)")
_DONE_RE = re.compile(r"\b(\w+)\.runner\.done\[.*\]\s*=(?!=)")
_CLEAR_RE = re.compile(r"\b(\w+)\.talk\.queue\.clear\(\)")


def world_setups() -> List[str]:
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
    wrong: List[str] = []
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
                    wrong.append(
                        f"{script.relative_to(REPO_ROOT)}:{k + 1}: {name}() marks missions done "
                        f"after {world}.begin(), which offered the first story: clear "
                        f"{world}.talk.queue and {world}.conversation after it, or set up "
                        f"before begin()"
                    )
    return wrong


# --- The build -----------------------------------------------------------------


def keep_built() -> None:
    BUILT.parent.mkdir(parents=True, exist_ok=True)
    now = [of_the_sources(), GAME_DLL.stat().st_mtime, VISION_DLL.stat().st_mtime]
    BUILT.write_text(json.dumps(now), encoding="utf-8")


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--only", nargs="+", default=[], help="Only what has such a word in it.")
    parser.add_argument("--overwrite", action="store_true", help="Format everything before.")
    cores = max(1, (os.cpu_count() or 2) * 3 // 4)
    parser.add_argument("--jobs", type=int, default=cores, help="So many programs at once.")
    parser.add_argument("--limit", type=float, default=60.0, help="Seconds, at most.")
    parser.add_argument("--shuffle", type=int, default=None, help="In an order by this seed.")
    parser.add_argument("--godot", default=os.environ.get("GODOT", "godot"))
    args = parser.parse_args()
    if shutil.which(args.godot) is None:
        print(f"No Godot at {args.godot}: set GODOT, or give --godot", file=sys.stderr)
        return 1
    if hasattr(os, "nice"):
        os.nice(19)  # (The game may be open: the tests keep out of its way.)
    passed = Passed()
    if args.overwrite and not overwrite(passed):
        return 1

    def wanted(name: str) -> bool:
        return not args.only or any(word in name for word in args.only)

    run = Run(args.limit, args.jobs)
    before: Dict[str, float] = {}
    if TIMES.exists():
        before = json.loads(TIMES.read_text(encoding="utf-8"))
    # The longest first, so that no core waits for a long one at the end.
    run.queue = [line for line in TESTS if wanted(line)]
    run.queue.sort(key=lambda line: -before.get(line, 1000.0))
    if args.shuffle is not None:
        import random

        random.Random(args.shuffle).shuffle(run.queue)
    asked = list(run.queue)

    timer = threading.Timer(args.limit, run.stop)
    timer.daemon = True
    timer.start()
    try:
        built = True
        if is_stale():
            # (No compiler server: it would stay, on every core at full priority.)
            # (Not incremental: that goes by the time of the files, see is_stale.)
            build = ["dotnet", "build", SOLUTION, "--nologo", "--no-incremental"]
            build += ["-p:UseSharedCompilation=false", "-nodeReuse:false"]
            built = command(run, "build", build)
            if built:
                keep_built()
        if built and not passed.has("import", imported()):
            cmd = [args.godot, "--headless", "--path", ".", "--import"]
            built = command(run, "import", cmd, godot=True)
            if built:
                passed.add("import", imported())
        if built:
            chores = file_checks(run, passed, wanted)
            if wanted("texts"):
                texts = [sys.executable, "dev/translations/translations.py", "check"]
                chores.append(("texts", lambda: command(run, "texts", texts)))
            if wanted("vision"):
                chores.append(
                    ("vision", lambda: command(run, "vision", ["dotnet", str(VISION_DLL)]))
                )
            for scene in SMOKE_SCENES:
                if wanted(scene):
                    chores.append((scene, lambda scene=scene: smoke(run, args.godot, scene)))
            # (The scenes first: they take the longest, on whatever computer.)
            chores.sort(
                key=lambda chore: (chore[0] not in SMOKE_SCENES, -before.get(chore[0], 1000.0))
            )
            asked += [name for name, _ in chores]
            share_out(run, args.godot, args.jobs, chores)
    finally:
        timer.cancel()
        run.stop()
        shutil.rmtree(run.data, ignore_errors=True)
        passed.save()

    walls = [m for o in run.outcomes for m in [TOUCHING_RE.search(o.output)] if m]
    if walls and not args.only:
        # (Over all the caves: each shard has only some of them.)
        share = sum(int(m.group(1)) for m in walls) / max(1, sum(int(m.group(2)) for m in walls))
        verdict = "PASS" if share < CAVES_TOUCHING_AT_MOST else "FAIL"
        said = f"FAIL: the players touch the walls {share:.0%} of the time"
        run.report("the caves are wide enough", verdict, 0.0, said)

    # What never began is not passed either.
    told = {outcome.name for outcome in run.outcomes}
    for name in asked:
        if name not in told:
            run.report(name, "NOT FINISHED", 0.0)
    return summary(run, before)


def smoke(run: Run, godot: str, scene: str) -> bool:
    """A scene really runs and draws, without an error."""
    cmd = [godot, "--headless", "--fixed-fps", "30", "--path", ".", "--quit-after"]
    cmd += [str(SMOKE_FRAMES), f"res://{scene}", "--", "--no-camera"]
    # (The land made for a region is kept there by the game, under a hash of what
    # it is made from: LandStore.)
    data = CACHE / "smoke"
    data.mkdir(parents=True, exist_ok=True)
    return command(run, scene, cmd, godot=True, data=str(data))


def share_out(run: Run, godot: str, jobs: int, chores: List[Chore]) -> None:
    """Never more programs at once than `jobs`: some run hosts of the rule tests
    from the start, the others the chores first, and then a host if there is
    enough left to do."""
    hosts = jobs if not chores else max(1, jobs - min(len(chores), max(1, jobs // 3)))
    hosts = min(hosts, len(run.queue))

    def work(number: int) -> None:
        while number >= hosts:
            with run.lock:
                chore = chores.pop(0) if chores else None
            if chore is None or run.is_over():
                break
            chore[1]()
        # (A host takes ten seconds to start.)
        if number < hosts or len(run.queue) > 2 * jobs:
            if run.queue and not run.is_over():
                host(run, godot, number)

    threads = [threading.Thread(target=work, args=(k,)) for k in range(max(jobs, 1))]
    for thread in threads:
        thread.start()
    for thread in threads:
        thread.join()


def summary(run: Run, before: Dict[str, float]) -> int:
    took = time.monotonic() - run.started
    print("\nThe slowest:")
    for outcome in sorted(run.outcomes, key=lambda o: -o.seconds)[:10]:
        print(f"  {outcome.seconds:5.1f} s  {outcome.name}")
    for loaded in run.loaded:
        print(f"A host started: {loaded}")
    # (Kept for the order of the next run; not those cut off.)
    before.update({o.name: round(o.seconds, 2) for o in run.outcomes if o.verdict == "PASS"})
    CACHE.mkdir(parents=True, exist_ok=True)
    TIMES.write_text(json.dumps(before, indent=1, sort_keys=True), encoding="utf-8")
    bad = [outcome for outcome in run.outcomes if outcome.verdict != "PASS"]
    for outcome in bad:
        print(f"{outcome.verdict}: {outcome.name}")
    print(
        f"{len(run.outcomes) - len(bad)} of {len(run.outcomes)} parts passed in {took:.1f} s"
        f" by {run.jobs} programs at once."
    )
    if any(outcome.verdict == "NOT FINISHED" for outcome in bad):
        print(
            "Not all was done in time. After a change of the coasts, of region.gd, of"
            " text_fit.gd,\nof an asset or of the C#, much is made anew once: run it with"
            " --limit 300 then."
        )
    return 1 if bad or not run.outcomes else 0


TESTS = rule_tests()

if __name__ == "__main__":
    sys.exit(main())
