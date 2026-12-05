#!/usr/bin/env python3
"""
Test the movements of Be a Dolphin: supermans and banks, lying on the floor.

Shows the mirrored camera picture with what the vision sees (the skeleton of
RTMPose, the head and the hands of YOLOX), and compares two ways of reading
the body side by side (see dev/movement/meters.py): from the **pose** (the
shoulders and the elbows) and from the **head and the hands**. For each: the
counted strokes, the lift, Mira's speed from the frequency of the strokes, and
the bank. See DESIGN.md, sections 5 and 17.

Set up the camera on the floor, about 2 m in front of the head of the player,
who lies on the belly with the hands at the temples and the elbows out.

    venv/bin/python dev/movement/movement_test.py                   # camera 0
    venv/bin/python dev/movement/movement_test.py --log             # + log (JSONL, numbers only)
    venv/bin/python dev/movement/movement_test.py --log --frames    # + the video (only with consent!)
    venv/bin/python dev/movement/movement_test.py --replay recordings/<name>.jsonl
    venv/bin/python dev/movement/movement_test.py --replay recordings/<name>.jsonl --fast \\
        --stroke-up 0.12 --hh-stroke-up 0.3

The logs go to recordings/, which git ignores: never commit recordings of people.

Keys: q or Esc quits, r resets the meters, space pauses a replay.
"""

import argparse
import dataclasses
import datetime
import json
import math
import pathlib
import statistics
import sys
import time
from typing import Iterator, List, Optional, Sequence, Tuple

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))

import cv2  # noqa: E402
import numpy as np  # noqa: E402

from meters import (  # noqa: E402
    FromHeadHands,
    FromPose,
    Meters,
    Reading,
    Settings,
    head_hands_settings,
    pose_settings,
)
from vision import (  # noqa: E402
    LEFT_ELBOW,
    REPO,
    RIGHT_ELBOW,
    SKELETON,
    Detection,
    HeadHands,
    Pose,
    PoseFollower,
    Source,
    Yolox,
    pick_head_hands,
)

FORMAT = 2
WINDOW = "Be a Dolphin: movement test"
HISTORY_SECONDS = 10.0
KEYPOINT_THRESHOLD = 0.3

GOLD = (60, 190, 240)
GREEN = (90, 220, 90)
ORANGE = (40, 140, 255)
CYAN = (230, 200, 60)
WHITE = (255, 255, 255)
GRAY = (140, 140, 140)
DARK = (30, 30, 30)

#: The two ways of reading the body: (name, colour).
METHODS = (("pose", GREEN), ("head+hands", ORANGE))


@dataclasses.dataclass
class Frame:
    t: float
    pose: Optional[Pose]
    source: Source
    detections: Sequence[Detection]
    ms: float
    picture: Optional[np.ndarray]
    width: int
    height: int


# ---------------------------------------------------------------- sources


def camera_frames(args: argparse.Namespace) -> Iterator[Frame]:
    backend = cv2.CAP_V4L2 if sys.platform.startswith("linux") else cv2.CAP_ANY
    capture = cv2.VideoCapture(args.camera, backend)
    if not capture.isOpened():
        raise SystemExit(f"Could not open the camera {args.camera}.")
    # MJPG keeps the full frame rate on Linux (the guidelines, 5.5).
    capture.set(cv2.CAP_PROP_FOURCC, cv2.VideoWriter_fourcc(*"MJPG"))
    capture.set(cv2.CAP_PROP_FRAME_WIDTH, args.width)
    capture.set(cv2.CAP_PROP_FRAME_HEIGHT, args.height)
    capture.set(cv2.CAP_PROP_FPS, 30)
    capture.set(cv2.CAP_PROP_BUFFERSIZE, 1)
    follower = PoseFollower(rtmo_every=args.rtmo_every, threads=args.threads)
    yolox = Yolox(threads=1)
    start = time.monotonic()
    try:
        while True:
            ok, bgr = capture.read()
            if not ok:
                print("The camera gave no frame.", file=sys.stderr)
                return
            t = time.monotonic() - start
            began = time.perf_counter()
            pose, source = follower.process(bgr)
            detections = yolox.detect(bgr)
            ms = (time.perf_counter() - began) * 1000
            yield Frame(t, pose, source, detections, ms, bgr, bgr.shape[1], bgr.shape[0])
    finally:
        capture.release()


def replay_frames(path: pathlib.Path) -> Iterator[Frame]:
    lines = path.read_text(encoding="utf-8").splitlines()
    header = json.loads(lines[0])
    if header.get("format") not in (1, FORMAT):
        raise SystemExit(f"{path}: expected the format 1 or {FORMAT}, got {header.get('format')}")
    video_path = path.with_suffix(".mp4")
    video = cv2.VideoCapture(str(video_path)) if video_path.exists() else None
    for line in lines[1:]:
        record = json.loads(line)
        picture = None
        if video is not None:
            ok, picture = video.read()
            picture = picture if ok else None
        pose = Pose.from_json(record["pose"]) if record["pose"] is not None else None
        detections = [Detection.from_json(d) for d in record.get("detections", [])]
        yield Frame(
            record["t"],
            pose,
            Source(record["source"]),
            detections,
            record["ms"],
            picture,
            header["width"],
            header["height"],
        )


# ---------------------------------------------------------------- drawing


def draw_camera(
    canvas: np.ndarray, frame: Frame, parts: HeadHands, readings: Sequence[Reading]
) -> None:
    """The mirrored picture (or black), what the vision sees, and the lines to lift above."""
    h, w = canvas.shape[:2]
    if frame.picture is not None:
        canvas[:] = cv2.resize(cv2.flip(frame.picture, 1), (w, h)) // 2 + 20
    else:
        canvas[:] = DARK
    sx, sy = w / frame.width, h / frame.height

    def point(x: float, y: float) -> Tuple[int, int]:
        return int((frame.width - 1 - x) * sx), int(y * sy)

    for (name, color), reading, settings in zip(METHODS, readings, SETTINGS):
        if math.isnan(reading.rest_y) or math.isnan(reading.unit):
            continue
        rest = int(reading.rest_y * sy)
        line = int((reading.rest_y - settings.stroke_up * reading.unit) * sy)
        cv2.line(canvas, (0, rest), (w, rest), color, 1)
        cv2.line(canvas, (0, line), (w, line), WHITE if reading.up else color, 3)
        x = 10 if name == "pose" else w - 230
        cv2.putText(
            canvas, f"{name}: lift above", (x, line - 8), cv2.FONT_HERSHEY_SIMPLEX, 0.6, color, 2
        )

    pose = frame.pose
    if pose is not None:
        for a, b in SKELETON:
            pa, pb = pose.seen(a, KEYPOINT_THRESHOLD), pose.seen(b, KEYPOINT_THRESHOLD)
            if pa and pb:
                cv2.line(canvas, point(pa.x, pa.y), point(pb.x, pb.y), WHITE, 2)
        for p in pose.keypoints:
            if p.score >= KEYPOINT_THRESHOLD:
                cv2.circle(canvas, point(p.x, p.y), 4, CYAN, -1)
        unit = readings[0].unit if not math.isnan(readings[0].unit) else 100.0
        for index, label in ((LEFT_ELBOW, "L"), (RIGHT_ELBOW, "R")):
            elbow = pose.seen(index, KEYPOINT_THRESHOLD)
            if elbow is None:
                continue
            x, y = point(elbow.x, elbow.y)
            size = int(0.25 * unit * sx)
            fin = np.array([[x - size // 2, y], [x + size // 2, y], [x, y - size]], dtype=np.int32)
            cv2.fillPoly(canvas, [fin], (180, 120, 60))
            cv2.polylines(canvas, [fin], True, WHITE, 2)
            cv2.putText(canvas, label, (x - 6, y + 22), cv2.FONT_HERSHEY_SIMPLEX, 0.7, WHITE, 2)

    # All the boxes of YOLOX thin, the chosen head and hands thick.
    for d in frame.detections:
        p0, p1 = point(d.x1, d.y0), point(d.x0, d.y1)
        cv2.rectangle(canvas, p0, p1, GRAY, 1)
    for box, label in ((parts.head, "head"), (parts.left_hand, "L"), (parts.right_hand, "R")):
        if box is None:
            continue
        p0, p1 = point(box.x1, box.y0), point(box.x0, box.y1)
        cv2.rectangle(canvas, p0, p1, ORANGE, 3)
        cv2.putText(canvas, label, (p0[0], p0[1] - 6), cv2.FONT_HERSHEY_SIMPLEX, 0.6, ORANGE, 2)
    if parts.left_hand and parts.right_hand:
        cv2.line(
            canvas,
            point(parts.left_hand.cx, parts.left_hand.cy),
            point(parts.right_hand.cx, parts.right_hand.cy),
            ORANGE,
            2,
        )
    if any(r.stroke for r in readings):
        cv2.rectangle(canvas, (0, 0), (w - 1, h - 1), WHITE, 12)


def draw_method(canvas: np.ndarray, name: str, color: tuple, reading: Reading) -> None:
    """The strokes, the lift, the speed bar and the bank gauge of one way of reading."""
    canvas[:] = DARK
    w = canvas.shape[1]

    def text(y: int, value: str, scale: float = 0.6, c: tuple = WHITE) -> None:
        cv2.putText(canvas, value, (16, y), cv2.FONT_HERSHEY_SIMPLEX, scale, c, 2)

    text(28, name, 0.8, color)
    text(62, f"strokes {reading.strokes}", 1.0)
    period = "-" if math.isnan(reading.period) else f"{reading.period:.1f} s"
    lift = "-" if math.isnan(reading.lift) else f"{reading.lift:+.2f}"
    text(
        92,
        f"lift {lift}  period {period}  hold {reading.hold:.1f}",
        c=color if reading.up else WHITE,
    )

    top = 106
    cv2.rectangle(canvas, (16, top), (w - 16, top + 24), GRAY, 2)
    cv2.rectangle(canvas, (16, top), (16 + int((w - 32) * reading.speed), top + 24), CYAN, -1)
    target = 16 + int((w - 32) * reading.target_speed)
    cv2.line(canvas, (target, top - 4), (target, top + 28), GOLD, 2)
    text(top + 48, f"speed {reading.speed:.2f}  {reading.gait}")

    top = 172
    middle = w // 2
    cv2.rectangle(canvas, (16, top), (w - 16, top + 22), GRAY, 2)
    cv2.line(canvas, (middle, top - 4), (middle, top + 26), WHITE, 1)
    end = middle + int((w // 2 - 16) * reading.bank)
    cv2.rectangle(canvas, (min(middle, end), top), (max(middle, end), top + 22), GOLD, -1)
    raw = "-" if math.isnan(reading.bank_raw) else f"{reading.bank_raw:+.2f}"
    turn = "straight" if reading.bank == 0 else ("right" if reading.bank > 0 else "left")
    text(top + 46, f"bank {raw} -> {turn}")


def draw_history(canvas: np.ndarray, histories: Sequence[List[Reading]]) -> None:
    """The lifts (thick) and the banks (thin) over time, each over its own threshold."""
    canvas[:] = DARK
    h, w = canvas.shape[:2]
    if not histories[0]:
        return
    now = histories[0][-1].t
    low, high = -1.0, 3.0

    def y_of(value: float) -> int:
        return int(h - 10 - (value - low) / (high - low) * (h - 20))

    def x_of(t: float) -> int:
        return int(w - (now - t) / HISTORY_SECONDS * w)

    cv2.line(canvas, (0, y_of(0.0)), (w, y_of(0.0)), GRAY, 1)
    cv2.line(canvas, (0, y_of(1.0)), (w, y_of(1.0)), GOLD, 1)
    for index, ((name, color), history, settings) in enumerate(zip(METHODS, histories, SETTINGS)):
        for attribute, scale, thickness in (
            ("lift", settings.stroke_up, 2),
            ("bank_raw", settings.bank_full, 1),
        ):
            points = [
                (x_of(r.t), y_of(getattr(r, attribute) / scale))
                for r in history
                if not math.isnan(getattr(r, attribute))
            ]
            if len(points) > 1:
                cv2.polylines(canvas, [np.array(points, dtype=np.int32)], False, color, thickness)
        for r in history:
            if r.stroke:
                y0 = 0 if index == 0 else h // 2
                cv2.line(canvas, (x_of(r.t), y0), (x_of(r.t), y0 + h // 2), color, 1)
    cv2.putText(
        canvas,
        "lift / stroke-up (thick), bank / bank-full (thin); gold: 1",
        (10, 22),
        cv2.FONT_HERSHEY_SIMPLEX,
        0.6,
        GRAY,
        1,
    )


# ---------------------------------------------------------------- main


def summarize(histories: Sequence[List[Reading]], frames: List[Frame]) -> None:
    if not frames:
        print("No frames.")
        return
    duration = frames[-1].t - frames[0].t
    n = len(frames)
    print(f"duration      {duration:.1f} s, {n} frames ({n / max(duration, 1e-6):.1f} fps)")
    seen = sum(1 for f in frames if f.pose is not None)
    rtmo = sum(1 for f in frames if f.source == Source.RTMO)
    print(f"pose seen     {100 * seen / n:.0f}% of the frames; RTMO in {100 * rtmo / n:.0f}%")
    print(f"vision        {statistics.mean(f.ms for f in frames):.0f} ms per frame on average")
    for (name, _), readings in zip(METHODS, histories):
        strokes = [r.t for r in readings if r.stroke]
        periods = [b - a for a, b in zip(strokes, strokes[1:])]
        lifts = [r.lift for r in readings if not math.isnan(r.lift)]
        banks = [r.bank_raw for r in readings if not math.isnan(r.bank_raw)]
        print(f"--- {name}")
        print(
            f"  read in     {100 * len(lifts) / n:.0f}% of the frames (lift), {100 * len(banks) / n:.0f}% (bank)"
        )
        print(
            f"  strokes     {len(strokes)}"
            + (f", median period {statistics.median(periods):.2f} s" if periods else "")
        )
        if lifts:
            print(f"  lift        max {max(lifts):.2f} units")
        if banks:
            print(f"  bank        from {min(banks):+.2f} to {max(banks):+.2f}")
        print(
            f"  full speed  {sum(1 for r in readings if r.speed > 0.9) / n * 100:.0f}% of the time"
        )


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    parser.add_argument("--camera", type=int, default=0)
    parser.add_argument("--width", type=int, default=1280)
    parser.add_argument("--height", type=int, default=720)
    parser.add_argument("--threads", type=int, default=2, help="the threads of RTMO")
    parser.add_argument(
        "--rtmo-every", type=int, default=10, help="run RTMO every N frames (0: only when lost)"
    )
    parser.add_argument(
        "--log", nargs="?", const="", default=None, help="log the poses (JSONL) to recordings/"
    )
    parser.add_argument(
        "--frames", action="store_true", help="also save the video next to the log (consent!)"
    )
    parser.add_argument("--replay", type=pathlib.Path, help="replay a log instead of the camera")
    parser.add_argument(
        "--fast", action="store_true", help="replay without a window and print the summary"
    )
    for prefix, defaults in (("", pose_settings()), ("hh-", head_hands_settings())):
        for field in dataclasses.fields(Settings):
            parser.add_argument(
                f"--{prefix}{field.name.replace('_', '-')}",
                type=float,
                default=getattr(defaults, field.name),
            )
    return parser.parse_args()


def settings_of(args: argparse.Namespace, prefix: str) -> Settings:
    return Settings(
        **{f.name: getattr(args, prefix + f.name) for f in dataclasses.fields(Settings)}
    )


SETTINGS: Tuple[Settings, Settings] = (pose_settings(), head_hands_settings())


def main() -> None:
    global SETTINGS
    args = parse_args()
    SETTINGS = (settings_of(args, ""), settings_of(args, "hh_"))
    meters = [Meters(s) for s in SETTINGS]
    from_pose, from_head_hands = FromPose(), FromHeadHands()

    log = None
    video = None
    if args.log is not None and args.replay is None:
        name = "movement_" + datetime.datetime.now().strftime("%Y-%m-%d_%H-%M-%S") + ".jsonl"
        path = pathlib.Path(args.log) if args.log else REPO / "recordings" / name
        path.parent.mkdir(parents=True, exist_ok=True)
        log = path.open("w", encoding="utf-8")
        print(f"Logging to {path}", file=sys.stderr)

    frames_source = replay_frames(args.replay) if args.replay else camera_frames(args)
    show = not args.fast
    if show:
        cv2.namedWindow(WINDOW, cv2.WINDOW_NORMAL)
        cv2.resizeWindow(WINDOW, 1600, 900)

    histories: Tuple[List[Reading], List[Reading]] = ([], [])
    recent: Tuple[List[Reading], List[Reading]] = ([], [])
    frames: List[Frame] = []
    last_wall = time.monotonic()
    fps = 0.0
    paused = False
    replay_start: Optional[Tuple[float, float]] = None
    try:
        for frame in frames_source:
            if log is not None:
                if log.tell() == 0:
                    header = {
                        "format": FORMAT,
                        "tool": "movement_test",
                        "width": frame.width,
                        "height": frame.height,
                    }
                    log.write(json.dumps(header) + "\n")
                    if args.frames:
                        video = cv2.VideoWriter(
                            str(pathlib.Path(log.name).with_suffix(".mp4")),
                            cv2.VideoWriter_fourcc(*"mp4v"),
                            30,
                            (frame.width, frame.height),
                        )
                record = {
                    "t": round(frame.t, 4),
                    "source": frame.source.value,
                    "ms": round(frame.ms, 1),
                    "pose": frame.pose.to_json() if frame.pose else None,
                    "detections": [d.to_json() for d in frame.detections],
                }
                log.write(json.dumps(record) + "\n")
                if video is not None and frame.picture is not None:
                    video.write(frame.picture)

            parts = pick_head_hands(frame.detections, frame.pose, frame.width)
            readings = (
                meters[0].step(frame.t, from_pose.read(frame.pose, meters[0].unit)),
                meters[1].step(frame.t, from_head_hands.read(parts, meters[1].unit)),
            )
            frames.append(dataclasses.replace(frame, picture=None))
            for reading, history, window in zip(readings, histories, recent):
                history.append(reading)
                window.append(reading)
                while window and window[0].t < reading.t - HISTORY_SECONDS:
                    window.pop(0)
            if not show:
                continue

            now = time.monotonic()
            fps = 0.9 * fps + 0.1 / max(now - last_wall, 1e-6)
            last_wall = now

            canvas = np.zeros((900, 1600, 3), dtype=np.uint8)
            draw_camera(canvas[0:630, 0:1120], frame, parts, readings)
            draw_method(canvas[0:270, 1120:1600], *METHODS[0], readings[0])
            draw_method(canvas[270:540, 1120:1600], *METHODS[1], readings[1])
            status = canvas[540:630, 1120:1600]
            cv2.putText(
                status,
                f"pose {frame.source.value}  vision {frame.ms:.0f} ms  {fps:.0f} fps",
                (16, 50),
                cv2.FONT_HERSHEY_SIMPLEX,
                0.6,
                GRAY,
                2,
            )
            draw_history(canvas[630:900, 0:1600], recent)
            cv2.imshow(WINDOW, canvas)

            if args.replay is not None:
                # Keep the pace of the recording.
                if replay_start is None:
                    replay_start = (time.monotonic(), frame.t)
                wait = frame.t - replay_start[1] - (time.monotonic() - replay_start[0])
                key = cv2.waitKey(max(1, int(wait * 1000))) & 0xFF
            else:
                key = cv2.waitKey(1) & 0xFF
            while True:
                if key in (ord("q"), 27):
                    return
                if key == ord("r"):
                    for m in meters:
                        m.reset()
                if key == ord(" ") and args.replay is not None:
                    paused = not paused
                if not paused:
                    break
                key = cv2.waitKey(50) & 0xFF
                replay_start = (time.monotonic(), frame.t)
            if cv2.getWindowProperty(WINDOW, cv2.WND_PROP_VISIBLE) < 1:
                return
    except KeyboardInterrupt:
        pass
    finally:
        if log is not None:
            log.close()
        if video is not None:
            video.release()
        if show:
            cv2.destroyAllWindows()
        summarize(histories, frames)


if __name__ == "__main__":
    main()
