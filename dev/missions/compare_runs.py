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
        --seeds 12 --b=--dt=0.1
"""

import argparse
import math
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


def rank_test(a: list, b: list) -> float:
    """Two-sided p-value of the Mann-Whitney rank test (normal approximation,
    ties averaged): how likely a difference this large is by the bot's luck
    alone. Small (below 0.05): the setups differ."""
    both = sorted([(v, 0) for v in a] + [(v, 1) for v in b])
    ranks = [0.0] * len(both)
    k = 0
    while k < len(both):
        j = k
        while j + 1 < len(both) and both[j + 1][0] == both[k][0]:
            j += 1
        for i in range(k, j + 1):
            ranks[i] = (k + j) / 2.0 + 1.0
        k = j + 1
    n_a, n_b = len(a), len(b)
    if n_a == 0 or n_b == 0:
        return 1.0
    u = sum(r for r, (_, group) in zip(ranks, both) if group == 0) - n_a * (n_a + 1) / 2.0
    mean = n_a * n_b / 2.0
    spread = math.sqrt(n_a * n_b * (n_a + n_b + 1) / 12.0)
    if spread == 0.0:
        return 1.0
    z = (abs(u - mean) - 0.5) / spread
    return math.erfc(max(z, 0.0) / math.sqrt(2.0))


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
    differ = []
    for mission in args.missions:
        medians = {}
        times = {}
        for name in setups:
            runs = [results[(mission, name, s)] for s in range(1, args.seeds + 1)]
            done = [r for r in runs if r["ok"]]
            failed = len(runs) - len(done)
            wall = sum(r["wall"] for r in runs)
            if done:
                took = [r["took"] for r in done]
                medians[name] = statistics.median(took)
                times[name] = took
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
            p = rank_test(times["A"], times["B"])
            if p < 0.05:
                differ.append(mission)
            print(
                f"{'':22}       rank test p = {p:.2f}"
                f"{'  (they differ)' if p < 0.05 else ''};"
                f" A {sorted(times['A'])}, B {sorted(times['B'])}"
            )
    print(f"Largest difference of the medians: {worst_gap * 100:.0f} %")
    print(
        "Differ beyond the bot's luck (p < 0.05): "
        + (", ".join(differ) if differ else "none")
        + ". With few seeds a real difference can hide in the luck: none"
        " found is not the same as none."
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())
