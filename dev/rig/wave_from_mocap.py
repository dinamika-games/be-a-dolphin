"""Take the castaway's wave for help from a motion capture of a real wave.

The source is trial 143_25 ("Waving") of the CMU Graphics Lab Motion Capture
Database (http://mocap.cs.cmu.edu, funded by NSF EIA-0196217; free for any
use), in the BVH conversion by Bruce Hahn (dev/rig/source/cmu_143_25.bvh).
From 3.3 s on, the subject waves the right arm overhead, side to side, about
2.5 times a second: this script cuts that into its cycles, puts each in the
frame of the trunk (so that it does not matter where the subject stands or
how they turn), averages them into one seamless loop and writes, for each of
SAMPLES moments of the loop, the direction of the upper arm, the forearm and
the hand, and how far the shoulders roll, in the axes of the castaway's model
(+X her left, +Y up, +Z her front).

Models.swim ("person") turns her bones to these directions (retargeting by
direction, as the bones of the two skeletons differ in length and rest).

Run:
    python3 dev/rig/wave_from_mocap.py dev/rig/source/cmu_143_25.bvh \
        assets/motions/castaway_wave.json
"""

import argparse
import json
import math
import pathlib
import sys
from typing import Dict, List, Sequence, Tuple

Vector = Tuple[float, float, float]
Matrix = Tuple[Vector, Vector, Vector]

# The overhead wave of the right arm in the trial (seconds).
WINDOW = (3.30, 4.47)
SAMPLES = 24


def add(a: Sequence[float], b: Sequence[float]) -> Vector:
    return (a[0] + b[0], a[1] + b[1], a[2] + b[2])


def sub(a: Sequence[float], b: Sequence[float]) -> Vector:
    return (a[0] - b[0], a[1] - b[1], a[2] - b[2])


def scale(a: Sequence[float], s: float) -> Vector:
    return (a[0] * s, a[1] * s, a[2] * s)


def dot(a: Sequence[float], b: Sequence[float]) -> float:
    return a[0] * b[0] + a[1] * b[1] + a[2] * b[2]


def cross(a: Sequence[float], b: Sequence[float]) -> Vector:
    return (a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0])


def unit(a: Sequence[float]) -> Vector:
    length = math.sqrt(dot(a, a))
    return scale(a, 1.0 / length)


def mat_mul(a: Matrix, b: Matrix) -> Matrix:
    return tuple(  # type: ignore[return-value]
        tuple(sum(a[i][k] * b[k][j] for k in range(3)) for j in range(3)) for i in range(3)
    )


def mat_vec(a: Matrix, v: Sequence[float]) -> Vector:
    return (dot(a[0], v), dot(a[1], v), dot(a[2], v))


def rotation(axis: str, degrees: float) -> Matrix:
    c = math.cos(math.radians(degrees))
    s = math.sin(math.radians(degrees))
    if axis == "X":
        return ((1, 0, 0), (0, c, -s), (0, s, c))
    if axis == "Y":
        return ((c, 0, s), (0, 1, 0), (-s, 0, c))
    return ((c, -s, 0), (s, c, 0), (0, 0, 1))


class Joint:
    def __init__(self, name: str, parent: int) -> None:
        self.name = name
        self.parent = parent
        self.offset: Vector = (0.0, 0.0, 0.0)
        self.channels: List[str] = []


def parse(path: pathlib.Path) -> Tuple[List[Joint], List[List[float]], float]:
    lines = [line.split() for line in path.read_text().splitlines()]
    joints: List[Joint] = []
    stack: List[int] = []
    current = -1
    k = 0
    while not lines[k] or lines[k][0] != "MOTION":
        words = lines[k]
        if words and words[0] in ("ROOT", "JOINT"):
            joints.append(Joint(words[1], stack[-1] if stack else -1))
            current = len(joints) - 1
        elif words and words[0] == "End":
            joints.append(Joint(joints[current].name + "_end", stack[-1]))
            current = len(joints) - 1
        elif words and words[0] == "{":
            stack.append(current)
        elif words and words[0] == "}":
            stack.pop()
        elif words and words[0] == "OFFSET":
            joints[current].offset = (float(words[1]), float(words[2]), float(words[3]))
        elif words and words[0] == "CHANNELS":
            joints[current].channels = words[2:]
        k += 1
    frames = int(lines[k + 1][1])
    frame_time = float(lines[k + 2][2])
    data = [[float(v) for v in lines[k + 3 + f]] for f in range(frames)]
    return joints, data, frame_time


def positions(joints: List[Joint], row: List[float]) -> Dict[str, Vector]:
    """Forward kinematics: where every joint is in one frame."""
    at: List[Vector] = []
    turn: List[Matrix] = []
    k = 0
    for joint in joints:
        local: Matrix = ((1, 0, 0), (0, 1, 0), (0, 0, 1))
        offset = list(joint.offset)
        for channel in joint.channels:
            value = row[k]
            k += 1
            if channel.endswith("position"):
                offset["XYZ".index(channel[0])] = value
            else:
                local = mat_mul(local, rotation(channel[0], value))
        if joint.parent < 0:
            at.append(tuple(offset))  # type: ignore[arg-type]
            turn.append(local)
        else:
            at.append(add(at[joint.parent], mat_vec(turn[joint.parent], offset)))
            turn.append(mat_mul(turn[joint.parent], local))
    return {joint.name: at[i] for i, joint in enumerate(joints)}


def measure(p: Dict[str, Vector]) -> Dict[str, object]:
    """The arm in the axes of the trunk, as the castaway's model has them."""
    up = unit(sub(p["Neck"], p["Hips"]))
    right = sub(p["RightArm"], p["LeftArm"])
    right = unit(sub(right, scale(up, dot(right, up))))
    front = cross(up, right)
    left = scale(right, -1.0)

    def model(v: Vector) -> List[float]:
        u = unit(v)
        return [round(dot(u, left), 4), round(dot(u, up), 4), round(dot(u, front), 4)]

    finger = p["RightHandIndex1"] if "RightHandIndex1" in p else p["RightFingerBase"]
    # The roll of the shoulders, positive with the right shoulder up (the
    # world of the trial is +Y up).
    shoulders = unit(sub(p["RightArm"], p["LeftArm"]))
    return {
        "upper_arm": model(sub(p["RightForeArm"], p["RightArm"])),
        "forearm": model(sub(p["RightHand"], p["RightForeArm"])),
        "hand": model(sub(finger, p["RightHand"])),
        "roll": math.asin(max(-1.0, min(1.0, shoulders[1]))),
    }


def sideways(sample: Dict[str, object]) -> float:
    """How far the forearm leans out from upright, in the plane of the body
    (radians, positive outward, to her right)."""
    forearm = sample["forearm"]
    assert isinstance(forearm, list)
    return math.atan2(-forearm[0], forearm[1])


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("source", type=pathlib.Path, help="the BVH of CMU trial 143_25")
    parser.add_argument("target", type=pathlib.Path, help="where to write the loop (JSON)")
    args = parser.parse_args()
    joints, data, frame_time = parse(args.source)
    first = int(WINDOW[0] / frame_time)
    last = int(WINDOW[1] / frame_time)
    samples = [measure(positions(joints, data[f])) for f in range(first, last + 1)]

    # The cycles: from one swing of the forearm through its middle outward to
    # the next.
    lean = [sideways(s) for s in samples]
    middle = sum(lean) / len(lean)
    starts = [
        k + (middle - lean[k]) / (lean[k + 1] - lean[k])
        for k in range(len(lean) - 1)
        if lean[k] < middle <= lean[k + 1]
    ]
    if len(starts) < 2:
        raise ValueError("no whole cycle of the wave in the window")
    cycles = list(zip(starts, starts[1:]))

    def at(position: float, key: str) -> List[float]:
        k = min(int(position), len(samples) - 2)
        t = position - k
        a = samples[k][key]
        b = samples[k + 1][key]
        if isinstance(a, float):
            return [a + (b - a) * t]  # type: ignore[operator]
        return [x + (y - x) * t for x, y in zip(a, b)]  # type: ignore[arg-type]

    loop = []
    for n in range(SAMPLES):
        moment: Dict[str, object] = {}
        for key in ("upper_arm", "forearm", "hand", "roll"):
            total = [0.0, 0.0, 0.0] if key != "roll" else [0.0]
            for start, end in cycles:
                value = at(start + (end - start) * n / SAMPLES, key)
                total = [a + b for a, b in zip(total, value)]
            if key == "roll":
                moment[key] = round(total[0] / len(cycles), 4)
            else:
                moment[key] = [round(c, 4) for c in unit(total)]
        loop.append(moment)
    period = sum(end - start for start, end in cycles) / len(cycles) * frame_time

    document = {
        "comment": (
            "Generated by dev/rig/wave_from_mocap.py from CMU Graphics Lab Motion Capture"
            " Database trial 143_25 (http://mocap.cs.cmu.edu, NSF EIA-0196217). Do not edit."
        ),
        "axes": "+X her left, +Y up, +Z her front (in the frame of her trunk)",
        "period": round(period, 4),
        "cycles": len(cycles),
        "samples": loop,
    }
    args.target.parent.mkdir(parents=True, exist_ok=True)
    args.target.write_text(json.dumps(document, indent=1) + "\n")
    print(f"Wrote {args.target}: {len(cycles)} cycles averaged, period {period:.3f} s")
    return 0


if __name__ == "__main__":
    sys.exit(main())
