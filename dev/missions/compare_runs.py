#!/usr/bin/env python3
"""Compare the bot's results on missions under two setups, with many seeds.

Each story mission given is played from its snapshot (dev/missions/play_mission.gd)
with seeds 1..N under setup A and under setup B (extra arguments for
play_mission.gd, e.g. ``--dt=0.1``), all in parallel. Prints, per mission and
setup, the median, the 90th percentile and the longest time from the offer
to the end, the median supermans, and the failures, so that a change (a
coarser step of the game, a faster rule) can be shown to keep the results.

Run:
    python3 dev/missions/compare_runs.py --missions bura the_first_shark \\
        --seeds 12 --a "" --b "--dt=0.1"
"""

import argparse
import concurrent.futures
import os
import pathlib
import re
import shlex
import statistics
import subprocess
import sys
import time

REPO = pathlib.Path(__file__).resolve().parents[2]
LINE = re.compile(r"seed (\d+)\s+offered after\s+(-?\d+) s, done in\s+(\d+) s,\s+(\d+) supermans")


def play(godot: str, mission: str, seed: int, extra: str) -> dict:
    """Play one mission with one seed; return its result."""
    cmd = [
        godot,
        "--headless",
        "--path",
        str(REPO),
        "--script",
        "dev/missions/play_mission.gd",
        "--",
        f"--mission={mission}",
        f"--seed={seed}",
        *shlex.split(extra),
    ]
    started = time.monotonic()
    out = subprocess.run(cmd, capture_output=True, text=True, timeout=3600).stdout
    wall = time.monotonic() - started
    match = LINE.search(out)
    if match is None:
        failure = next((l.strip() for l in out.splitlines() if "FAIL" in l), "no result")
        return {"ok": False, "why": failure, "wall": wall}
    return {
        "ok": True,
        "took": int(match.group(3)),
        "supermans": int(match.group(4)),
        "wall": wall,
    }


def percentile(values: list, share: float) -> float:
    ordered = sorted(values)
    return ordered[min(len(ordered) - 1, int(round(share * (len(ordered) - 1))))]


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--missions", nargs="+", required=True)
    parser.add_argument("--seeds", type=int, default=12)
    parser.add_argument("--a", default="", help="arguments of setup A")
    parser.add_argument("--b", default="--dt=0.1", help="arguments of setup B")
    parser.add_argument("--jobs", type=int, default=max(1, (os.cpu_count() or 2) - 1))
    parser.add_argument("--godot", default=os.environ.get("GODOT", "godot"))
    args = parser.parse_args()

    setups = {"A": args.a, "B": args.b}
    work = [
        (mission, name, seed)
        for mission in args.missions
        for name in setups
        for seed in range(1, args.seeds + 1)
    ]
    results: dict = {}
    with concurrent.futures.ThreadPoolExecutor(max_workers=args.jobs) as pool:
        futures = {
            pool.submit(play, args.godot, mission, seed, setups[name]): (mission, name, seed)
            for mission, name, seed in work
        }
        for future in concurrent.futures.as_completed(futures):
            key = futures[future]
            results[key] = future.result()

    print(f'A: "{args.a}"   B: "{args.b}"   {args.seeds} seeds each')
    print(f"{'mission':22} setup  median    p90   longest  supermans  failed  computer")
    worst_gap = 0.0
    for mission in args.missions:
        medians = {}
        for name in setups:
            runs = [results[(mission, name, s)] for s in range(1, args.seeds + 1)]
            done = [r for r in runs if r["ok"]]
            failed = len(runs) - len(done)
            wall = sum(r["wall"] for r in runs)
            if done:
                took = [r["took"] for r in done]
                medians[name] = statistics.median(took)
                print(
                    f"{mission:22} {name:5} {statistics.median(took):6.0f} s"
                    f" {percentile(took, 0.9):5.0f} s {max(took):6.0f} s"
                    f" {statistics.median([r['supermans'] for r in done]):8.0f}"
                    f" {failed:7d} {wall:8.0f} s"
                )
            else:
                print(f"{mission:22} {name:5}  all failed")
            for run in runs:
                if not run["ok"]:
                    print(f"{'':22}       {run['why']}")
        if len(medians) == 2 and medians["A"] > 0:
            worst_gap = max(worst_gap, abs(medians["B"] - medians["A"]) / medians["A"])
    print(f"Largest difference of the medians: {worst_gap * 100:.0f} %")
    return 0


if __name__ == "__main__":
    sys.exit(main())
