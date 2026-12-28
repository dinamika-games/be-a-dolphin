"""Take how the snorkellers and the scuba divers swim from motion captures of
real swimmers.

No free capture of scuba diving or snorkelling exists (the CMU, HDM05, Bandai
Namco and Cologne databases have none; see tow_from_mocap.py), but the CMU
Graphics Lab Motion Capture Database (http://mocap.cs.cmu.edu, funded by NSF
EIA-0196217; free for any use; the BVH conversion by Bruce Hahn, the mirror
github.com/una-dinosauria/cmu-mocap) has two swimmers, subjects 125 and 126
("Swimming", "Swimming 2"), who swim the strokes lying prone on a stool. The
strokes of the divers are those strokes:

* the frog kick of the scuba divers (the kick that the divers' courses teach
  to keep the silt down) is the kick of the breast stroke, the legs only:
  the knees draw up and out, the feet turn and sweep back together;
* the flutter kick of the divers and the snorkellers is the kick of the
  free style, slower and wider with fins;
* a snorkeller who swims off fast swims the free style (the crawl), and the
  children in their vests swim the breast stroke with their heads up;
* the swimmers swim the breast stroke, the crawl and the back stroke (126_01,
  126_02: subject 126 lying on their back on the stool).

The script cuts each trial into its cycles (the breast stroke from the moment
the knees are drawn up most to the next, the crawl and the back stroke from the left
hand's reach forward to the next, the flutter kick from one bend of the left knee to
the next), resamples each cycle to PHASES frames and averages the cycles, so
that each clip is one clean loop (its last frame runs into its first). It
writes, for every frame, the direction of each bone of the divers' skeleton
(21 bones: dev: diver_*.glb) in the frame of the swimmer's hips (+X their
left, +Y towards the head, +Z their front), as VetMotion's clips are: DiverMotion
turns each bone to its direction (retargeting by direction, the skeletons
differ in length and rest). Each clip also has its period (seconds, as the
subject swam it) and `roll`, how far the shoulders roll about the length of
the body (radians, positive with the right shoulder up), for the crawl.

Run:
    python3 dev/rig/divers_from_mocap.py dev/rig/source/cmu_swim \\
        assets/motions/divers.json
(the folder holds the trials 125_01, 125_02, 125_06, 126_01, 126_02, 126_03,
126_04, 126_05, 126_10, 126_11 and 126_12 as BVH, named so: 126_03.bvh...; two
swimmers, so that the loops are not one person's habits)

The trials in dev/rig/source/cmu_swim/ are cut to what this script uses:
the frames from half a second before the first cycle to half a second after
the last (the calibration pose and the subject lying down left out: frames
281-4071 of 125_01, 271-4249 of 125_02, 120-4885 of 125_06, 280-2504 of
126_03, 120-1592 of 126_04, 121-1499 of 126_05, 120-1254 of 126_10, 120-1799
of 126_11, 120-2376 of 126_12, 562-2363 of 126_01, 288-1642 of 126_02 (its
first 3.5 s the subject rests, the arms overhead), counted from 0 in the full
trials); the toes,
the index fingers and the thumbs, whose turns nothing here reads, made end
sites (so the feet end at LeftFoot_end, the hands at LeftFingerBase_end); and
the channels that are 0 in every frame (the hip joints, one axis of each
forearm and hand) left out. The loops are the same as from the full trials.
"""

import argparse
import json
import math
import pathlib
import sys
from typing import Callable, Dict, List, Sequence, Tuple

import wave_from_mocap as mocap

Vector = mocap.Vector

# The bones of the divers, each from a joint of the capture to another.
BONES = {
    "spine": ("LowerBack", "Spine1"),
    "chest": ("Spine1", "Neck1"),
    "neck": ("Neck1", "Head"),
    "head": ("Head", "Head_end"),
    "clavicle_L": ("Spine1", "LeftArm"),
    "upper_arm_L": ("LeftArm", "LeftForeArm"),
    "forearm_L": ("LeftForeArm", "LeftHand"),
    "hand_L": ("LeftHand", "LeftFingerBase_end"),
    "clavicle_R": ("Spine1", "RightArm"),
    "upper_arm_R": ("RightArm", "RightForeArm"),
    "forearm_R": ("RightForeArm", "RightHand"),
    "hand_R": ("RightHand", "RightFingerBase_end"),
    "thigh_L": ("LeftUpLeg", "LeftLeg"),
    "shin_L": ("LeftLeg", "LeftFoot"),
    "foot_L": ("LeftFoot", "LeftFoot_end"),
    "thigh_R": ("RightUpLeg", "RightLeg"),
    "shin_R": ("RightLeg", "RightFoot"),
    "foot_R": ("RightFoot", "RightFoot_end"),
}
LEGS = [b for b in BONES if b.split("_")[0] in ("thigh", "shin", "foot")]

# The trials of each stroke.
BREAST = ["125_01", "125_02", "126_03", "126_04", "126_05"]
CRAWL = ["125_06", "126_10", "126_11", "126_12"]
BACK = ["126_01", "126_02"]
# Frames of a cycle.
PHASES = 32
# The shortest cycle of each stroke (seconds), to tell its beats from noise,
# and the longest (a cycle longer is a pause or a stumble: left out).
CYCLE = {
    "breast": (1.2, 3.2),
    "crawl": (1.2, 3.5),
    "flutter": (0.3, 1.2),
    "back": (1.8, 4.0),
}


def knee(p: Dict[str, Vector], side: str) -> float:
    """How far a knee is bent (degrees)."""
    thigh = mocap.unit(mocap.sub(p[f"{side}Leg"], p[f"{side}UpLeg"]))
    shin = mocap.unit(mocap.sub(p[f"{side}Foot"], p[f"{side}Leg"]))
    return math.degrees(math.acos(max(-1.0, min(1.0, mocap.dot(thigh, shin)))))


def hips_frame(p: Dict[str, Vector]) -> Tuple[Vector, Vector, Vector]:
    """The axes of the hips: the swimmer's left, towards the head, the front."""
    left = mocap.unit(mocap.sub(p["LeftUpLeg"], p["RightUpLeg"]))
    head = mocap.sub(p["Spine"], p["Hips"])
    head = mocap.unit(mocap.sub(head, mocap.scale(left, mocap.dot(head, left))))
    return left, head, mocap.cross(left, head)


def sample(p: Dict[str, Vector]) -> Dict[str, Vector]:
    left, head, front = hips_frame(p)
    out: Dict[str, Vector] = {}
    for bone, (a, b) in BONES.items():
        d = mocap.unit(mocap.sub(p[b], p[a]))
        out[bone] = (mocap.dot(d, left), mocap.dot(d, head), mocap.dot(d, front))
    # The roll of the shoulders about the body's length: up is the swimmer's
    # back (-front); positive with the right shoulder up.
    shoulders = mocap.unit(mocap.sub(p["RightArm"], p["LeftArm"]))
    out["roll"] = (math.asin(max(-1.0, min(1.0, -mocap.dot(shoulders, front)))), 0.0, 0.0)
    return out


def smooth(values: Sequence[float], width: int) -> List[float]:
    out = []
    for k in range(len(values)):
        window = values[max(0, k - width) : k + width + 1]
        out.append(sum(window) / len(window))
    return out


def peaks(values: Sequence[float], frame_time: float, shortest: float) -> List[int]:
    """The frames where `values` is highest, at least `shortest` seconds apart."""
    apart = int(shortest / frame_time)
    found: List[int] = []
    for k in range(1, len(values) - 1):
        if values[k] >= values[k - 1] and values[k] > values[k + 1]:
            window = values[max(0, k - apart // 2) : k + apart // 2 + 1]
            if values[k] >= max(window) and (not found or k - found[-1] >= apart):
                found.append(k)
    return found


def cycles(
    trials: List[pathlib.Path], stroke: str, marker: Callable[[Dict[str, Vector]], float]
) -> Tuple[List[Dict[str, List[float]]], float, int]:
    """The averaged cycle of a stroke over all its trials, its mean period and
    how many cycles went into it."""
    shortest, longest = CYCLE[stroke]
    sums: List[Dict[str, List[float]]] = [{} for _ in range(PHASES)]
    periods: List[float] = []
    for path in trials:
        joints, data, frame_time = mocap.parse(path)
        frames = [mocap.positions(joints, row) for row in data]
        samples = [sample(p) for p in frames]
        marks = smooth([marker(p) for p in frames], max(1, int(0.04 / frame_time)))
        found = peaks(marks, frame_time, shortest)
        for a, b in zip(found, found[1:]):
            period = (b - a) * frame_time
            if period > longest:
                continue
            periods.append(period)
            for k in range(PHASES):
                f = a + (b - a) * k / PHASES
                i = int(f)
                u = f - i
                one = samples[i]
                two = samples[min(i + 1, len(frames) - 1)]
                for bone in one:
                    v = [one[bone][c] * (1.0 - u) + two[bone][c] * u for c in range(3)]
                    acc = sums[k].setdefault(bone, [0.0, 0.0, 0.0])
                    for c in range(3):
                        acc[c] += v[c]
    count = len(periods)
    if count == 0:
        raise SystemExit(f"no cycles of {stroke} found")
    clip = []
    for k in range(PHASES):
        frame: Dict[str, List[float]] = {}
        for bone, acc in sums[k].items():
            if bone == "roll":
                frame["roll"] = [round(acc[0] / count, 4)]
            else:
                d = mocap.unit(tuple(acc))  # type: ignore[arg-type]
                frame[bone] = [round(c, 4) for c in d]
        clip.append(frame)
    return clip, sum(periods) / count, count


def mean_knee(p: Dict[str, Vector]) -> float:
    return 0.5 * (knee(p, "Left") + knee(p, "Right"))


def reach(p: Dict[str, Vector]) -> float:
    """How far forward (towards the head) the left hand reaches."""
    left, head, _front = hips_frame(p)
    return mocap.dot(mocap.sub(p["LeftHand"], p["Hips"]), head)


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("source", type=pathlib.Path, help="the folder of the BVH trials")
    parser.add_argument("output", type=pathlib.Path, help="the JSON to write")
    args = parser.parse_args()
    breast = [args.source / f"{t}.bvh" for t in BREAST]
    crawl = [args.source / f"{t}.bvh" for t in CRAWL]
    back = [args.source / f"{t}.bvh" for t in BACK]
    result: Dict[str, object] = {
        "comment": (
            "Generated by dev/rig/divers_from_mocap.py from CMU Graphics Lab Motion Capture"
            " Database trials " + ", ".join(BREAST + CRAWL + BACK) + " (http://mocap.cs.cmu.edu,"
            " NSF EIA-0196217). Do not edit."
        ),
        "axes": "+X their left, +Y towards the head, +Z their front (in the frame of the hips)",
        "clips": {},
    }
    clips: Dict[str, object] = {}
    for name, trials, marker, stroke in [
        ("breast", breast, mean_knee, "breast"),
        ("crawl", crawl, reach, "crawl"),
        ("flutter", crawl, lambda p: knee(p, "Left"), "flutter"),
        ("back", back, reach, "back"),
    ]:
        clip, period, count = cycles(trials, stroke, marker)
        if name == "flutter":
            # Only the legs beat in it.
            clip = [{b: f[b] for b in LEGS} for f in clip]
        clips[name] = {"period": round(period, 3), "cycles": count, "frames": clip}
        print(f"{name}: {count} cycles, period {period:.2f} s", file=sys.stderr)
    result["clips"] = clips
    args.output.write_text(json.dumps(result, indent=1) + "\n")
    return 0


if __name__ == "__main__":
    sys.exit(main())
