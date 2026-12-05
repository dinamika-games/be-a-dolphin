"""
Find the player with RTMO, follow them with RTMPose-t, and find their head and
hands with YOLOX, as the game will (DESIGN.md, section 15), in Python, for the
movement test.

* RTMPose-t (about 13 ms) follows the player on every frame in the box of the
  previous pose; RTMO (about 70 ms) looks at the whole picture when the player
  was lost, and every few frames to check that we still follow the right person.
* YOLOX Body-Head-Hand (nano) finds the heads and the hands on every frame; we
  keep the head of the player and the two hands nearest to it.
"""

import dataclasses
import enum
import pathlib
from typing import List, Optional, Sequence

import cv2
import numpy as np
import onnxruntime

REPO = pathlib.Path(__file__).resolve().parent.parent.parent
RTMO_MODEL = REPO / "scenes" / "vision" / "rtmo" / "model" / "rtmo_t_body7_416x416.onnx"
RTMPOSE_MODEL = REPO / "scenes" / "vision" / "rtmpose" / "model" / "rtmpose_t_body7_256x192.onnx"
YOLOX_MODEL = REPO / "scenes" / "vision" / "yolox" / "model" / "yolox_n_body_head_hand_Nx3xHxW.onnx"

KEYPOINT_NAMES = (
    "nose",
    "left_eye",
    "right_eye",
    "left_ear",
    "right_ear",
    "left_shoulder",
    "right_shoulder",
    "left_elbow",
    "right_elbow",
    "left_wrist",
    "right_wrist",
    "left_hip",
    "right_hip",
    "left_knee",
    "right_knee",
    "left_ankle",
    "right_ankle",
)

NOSE, LEFT_EYE, RIGHT_EYE, LEFT_EAR, RIGHT_EAR = 0, 1, 2, 3, 4
LEFT_SHOULDER, RIGHT_SHOULDER, LEFT_ELBOW, RIGHT_ELBOW = 5, 6, 7, 8
LEFT_WRIST, RIGHT_WRIST = 9, 10

#: The bones to draw, as pairs of key points.
SKELETON = (
    (LEFT_SHOULDER, RIGHT_SHOULDER),
    (LEFT_SHOULDER, LEFT_ELBOW),
    (LEFT_ELBOW, LEFT_WRIST),
    (RIGHT_SHOULDER, RIGHT_ELBOW),
    (RIGHT_ELBOW, RIGHT_WRIST),
    (LEFT_SHOULDER, 11),
    (RIGHT_SHOULDER, 12),
    (11, 12),
    (11, 13),
    (13, 15),
    (12, 14),
    (14, 16),
    (LEFT_EAR, LEFT_EYE),
    (LEFT_EYE, NOSE),
    (NOSE, RIGHT_EYE),
    (RIGHT_EYE, RIGHT_EAR),
)


class Source(enum.Enum):
    """Which model found the pose."""

    NONE = "none"
    RTMO = "rtmo"
    RTMPOSE = "rtmpose"


@dataclasses.dataclass(frozen=True)
class Keypoint:
    x: float
    y: float
    score: float


@dataclasses.dataclass(frozen=True)
class Pose:
    """The 17 COCO key points of one person, in frame pixels (not mirrored)."""

    keypoints: Sequence[Keypoint]

    def seen(self, index: int, threshold: float) -> Optional[Keypoint]:
        point = self.keypoints[index]
        return point if point.score >= threshold else None

    def box(self, threshold: float) -> Optional[tuple]:
        """The box (x0, y0, x1, y1) around the confident key points; None if there are none."""
        points = [p for p in self.keypoints if p.score >= threshold]
        if not points:
            return None
        xs = [p.x for p in points]
        ys = [p.y for p in points]
        return (min(xs), min(ys), max(xs), max(ys))

    def to_json(self) -> list:
        return [[round(p.x, 1), round(p.y, 1), round(p.score, 3)] for p in self.keypoints]

    @staticmethod
    def from_json(data: list) -> "Pose":
        return Pose(tuple(Keypoint(float(x), float(y), float(s)) for x, y, s in data))


def _session(path: pathlib.Path, threads: int) -> onnxruntime.InferenceSession:
    if path.stat().st_size < 1024:
        raise SystemExit(f"{path} is a Git LFS pointer, not the model; run: git lfs pull")
    options = onnxruntime.SessionOptions()
    options.graph_optimization_level = onnxruntime.GraphOptimizationLevel.ORT_ENABLE_ALL
    options.intra_op_num_threads = threads
    options.inter_op_num_threads = 1
    options.log_severity_level = 3
    options.add_session_config_entry("session.intra_op.allow_spinning", "0")
    return onnxruntime.InferenceSession(str(path), options, providers=["CPUExecutionProvider"])


class Rtmo:
    """RTMO-t: all the persons in the whole picture (letterboxed into 416 x 416, BGR, 0..255)."""

    SIZE = 416
    PERSON_THRESHOLD = 0.3

    def __init__(self, threads: int = 2) -> None:
        self._session = _session(RTMO_MODEL, threads)
        self._input = self._session.get_inputs()[0].name

    def estimate(self, bgr: np.ndarray) -> List[Pose]:
        height, width = bgr.shape[:2]
        scale = min(self.SIZE / width, self.SIZE / height)
        w, h = int(round(width * scale)), int(round(height * scale))
        pad_x, pad_y = (self.SIZE - w) // 2, (self.SIZE - h) // 2
        canvas = np.full((self.SIZE, self.SIZE, 3), 114, dtype=np.uint8)
        canvas[pad_y : pad_y + h, pad_x : pad_x + w] = cv2.resize(
            bgr, (w, h), interpolation=cv2.INTER_LINEAR
        )
        tensor = canvas.transpose(2, 0, 1)[None].astype(np.float32)

        dets, keypoints = self._session.run(["dets", "keypoints"], {self._input: tensor})
        poses = []
        for det, points in zip(dets[0], keypoints[0]):
            if det[4] < self.PERSON_THRESHOLD:
                continue
            poses.append(
                Pose(
                    tuple(
                        Keypoint(float((x - pad_x) / scale), float((y - pad_y) / scale), float(s))
                        for x, y, s in points
                    )
                )
            )
        return poses


class RtmPose:
    """RTMPose-t: the pose of one person in a box (top-down, 192 x 256, RGB, normalized, SimCC)."""

    WIDTH, HEIGHT = 192, 256
    MEAN = np.array([123.675, 116.28, 103.53], dtype=np.float32)
    STD = np.array([58.395, 57.12, 57.375], dtype=np.float32)

    #: The key points from which a pose gives the box of the next frame.
    TRACK_THRESHOLD = 0.4
    #: The key points from which a pose of RTMO gives the first box.
    SEED_THRESHOLD = 0.3
    #: A box needs at least this many confident key points.
    MIN_KEYPOINTS = 5

    def __init__(self, threads: int = 1) -> None:
        self._session = _session(RTMPOSE_MODEL, threads)
        self._input = self._session.get_inputs()[0].name
        self._box: Optional[tuple] = None  # center x, center y, width, height in frame pixels

    @property
    def tracking(self) -> bool:
        return self._box is not None

    def seed(self, pose: Pose) -> bool:
        return self._set_box(pose, self.SEED_THRESHOLD)

    def lose(self) -> None:
        self._box = None

    def track(self, bgr: np.ndarray) -> Optional[Pose]:
        if self._box is None:
            return None
        cx, cy, w, h = self._box
        # The affine map from the box (padded by 1.25, in the aspect of the input) to the input.
        sx, sy = self.WIDTH / w, self.HEIGHT / h
        matrix = np.array(
            [[sx, 0, -(cx - w / 2) * sx], [0, sy, -(cy - h / 2) * sy]], dtype=np.float32
        )
        crop = cv2.warpAffine(
            bgr, matrix, (self.WIDTH, self.HEIGHT), flags=cv2.INTER_LINEAR, borderValue=(0, 0, 0)
        )
        rgb = crop[:, :, ::-1].astype(np.float32)
        tensor = ((rgb - self.MEAN) / self.STD).transpose(2, 0, 1)[None]

        simcc_x, simcc_y = self._session.run(["simcc_x", "simcc_y"], {self._input: tensor})
        bx = simcc_x[0].argmax(axis=1)
        by = simcc_y[0].argmax(axis=1)
        scores = np.minimum(simcc_x[0].max(axis=1), simcc_y[0].max(axis=1))
        keypoints = tuple(
            Keypoint(
                float(cx - w / 2 + bx[k] / 2 * w / self.WIDTH),
                float(cy - h / 2 + by[k] / 2 * h / self.HEIGHT),
                float(scores[k]),
            )
            for k in range(len(KEYPOINT_NAMES))
        )
        pose = Pose(keypoints)
        if not self._set_box(pose, self.TRACK_THRESHOLD):
            return None
        return pose

    def _set_box(self, pose: Pose, threshold: float) -> bool:
        points = [p for p in pose.keypoints if p.score >= threshold]
        if len(points) < self.MIN_KEYPOINTS:
            self._box = None
            return False
        x0, x1 = min(p.x for p in points), max(p.x for p in points)
        y0, y1 = min(p.y for p in points), max(p.y for p in points)
        w, h = (x1 - x0) * 1.25, (y1 - y0) * 1.25
        if w * self.HEIGHT > h * self.WIDTH:
            h = w * self.HEIGHT / self.WIDTH
        else:
            w = h * self.WIDTH / self.HEIGHT
        self._box = ((x0 + x1) / 2, (y0 + y1) / 2, max(w, 1.0), max(h, 1.0))
        return True


def _overlap(a: tuple, b: tuple) -> float:
    """Intersection over union of two boxes (x0, y0, x1, y1)."""
    ix = max(0.0, min(a[2], b[2]) - max(a[0], b[0]))
    iy = max(0.0, min(a[3], b[3]) - max(a[1], b[1]))
    inter = ix * iy
    union = (a[2] - a[0]) * (a[3] - a[1]) + (b[2] - b[0]) * (b[3] - b[1]) - inter
    return inter / union if union > 0 else 0.0


def pick_player(poses: Sequence[Pose], frame_width: int, threshold: float = 0.5) -> Optional[Pose]:
    """
    The player: the person with a head and the widest shoulders, penalized by
    the distance from the middle (the guidelines, 6.6), so that a parent next
    to the child does not steal the game.
    """
    best, best_score = None, 0.0
    for pose in poses:
        if pose.seen(NOSE, threshold) is None and pose.seen(LEFT_EYE, threshold) is None:
            continue
        left, right = pose.seen(LEFT_SHOULDER, threshold), pose.seen(RIGHT_SHOULDER, threshold)
        box = pose.box(threshold)
        if box is None:
            continue
        size = abs(left.x - right.x) if left and right else (box[2] - box[0]) * 0.5
        off_center = abs((box[0] + box[2]) / 2 / frame_width - 0.5) * 2
        score = size * (1 - 0.5 * off_center)
        if score > best_score:
            best, best_score = pose, score
    return best


class PoseFollower:
    """RTMPose-t on every frame; RTMO when lost and every `rtmo_every` frames (0: only when lost)."""

    KEYPOINT_THRESHOLD = 0.5

    def __init__(self, rtmo_every: int = 10, threads: int = 2) -> None:
        onnxruntime.disable_telemetry_events()
        self.rtmo_every = rtmo_every
        self._finder = Rtmo(threads)
        self._tracker = RtmPose(1)
        self._frames_since_rtmo = 0

    def process(self, bgr: np.ndarray) -> tuple:
        """(pose or None, the source)."""
        pose = self._tracker.track(bgr)
        self._frames_since_rtmo += 1
        due = self.rtmo_every > 0 and self._frames_since_rtmo >= self.rtmo_every
        if pose is not None and not due:
            return pose, Source.RTMPOSE

        self._frames_since_rtmo = 0
        found = self._finder.estimate(bgr)
        player = pick_player(found, bgr.shape[1], self.KEYPOINT_THRESHOLD)
        if pose is not None:
            # A check: keep following the person we follow, if RTMO still sees them,
            # and re-seed from RTMO (which sees the whole picture) to stop any drift.
            tracked = pose.box(RtmPose.TRACK_THRESHOLD)
            same = [p for p in found if p.box(RtmPose.SEED_THRESHOLD) is not None]
            same.sort(key=lambda p: -_overlap(tracked, p.box(RtmPose.SEED_THRESHOLD)))
            if same and _overlap(tracked, same[0].box(RtmPose.SEED_THRESHOLD)) > 0.3:
                player = same[0]
            elif player is None:
                return pose, Source.RTMPOSE
        if player is not None and self._tracker.seed(player):
            return player, Source.RTMO
        self._tracker.lose()
        return None, Source.NONE


# ---------------------------------------------------------------- YOLOX: heads and hands

HEAD, HAND = 1, 2


@dataclasses.dataclass(frozen=True)
class Detection:
    """A box of YOLOX in frame pixels (not mirrored); `kind` is HEAD or HAND."""

    kind: int
    x0: float
    y0: float
    x1: float
    y1: float
    score: float

    @property
    def cx(self) -> float:
        return (self.x0 + self.x1) / 2

    @property
    def cy(self) -> float:
        return (self.y0 + self.y1) / 2

    @property
    def height(self) -> float:
        return self.y1 - self.y0

    def to_json(self) -> list:
        return (
            [self.kind]
            + [round(v, 1) for v in (self.x0, self.y0, self.x1, self.y1)]
            + [round(self.score, 3)]
        )

    @staticmethod
    def from_json(data: list) -> "Detection":
        return Detection(int(data[0]), *(float(v) for v in data[1:]))


@dataclasses.dataclass(frozen=True)
class HeadHands:
    """The head of the player and their hands, by the side of the body (None where not seen)."""

    head: Optional[Detection]
    left_hand: Optional[Detection]
    right_hand: Optional[Detection]


class Yolox:
    """YOLOX Body-Head-Hand nano: letterboxed to the top left, BGR, 0..255; NMS per class."""

    WIDTH, HEIGHT = 416, 256
    SCORE_THRESHOLD = 0.35
    NMS_THRESHOLD = 0.45

    def __init__(self, threads: int = 1) -> None:
        self._session = _session(YOLOX_MODEL, threads)
        self._input = self._session.get_inputs()[0].name
        grids, strides = [], []
        for stride in (8, 16, 32):
            h, w = self.HEIGHT // stride, self.WIDTH // stride
            ys, xs = np.mgrid[0:h, 0:w]
            grids.append(np.stack([xs.ravel(), ys.ravel()], axis=1))
            strides.append(np.full((h * w, 1), stride))
        self._grid = np.concatenate(grids).astype(np.float32)
        self._stride = np.concatenate(strides).astype(np.float32)

    def detect(self, bgr: np.ndarray) -> List[Detection]:
        """The heads and the hands in the frame."""
        height, width = bgr.shape[:2]
        scale = min(self.WIDTH / width, self.HEIGHT / height)
        w, h = int(round(width * scale)), int(round(height * scale))
        canvas = np.full((self.HEIGHT, self.WIDTH, 3), 114, dtype=np.uint8)
        canvas[:h, :w] = cv2.resize(bgr, (w, h), interpolation=cv2.INTER_LINEAR)
        tensor = canvas.transpose(2, 0, 1)[None].astype(np.float32)
        (output,) = self._session.run(None, {self._input: tensor})
        rows = output[0]
        centers = (rows[:, 0:2] + self._grid) * self._stride
        sizes = np.exp(rows[:, 2:4]) * self._stride
        result: List[Detection] = []
        for kind in (HEAD, HAND):
            scores = rows[:, 4] * rows[:, 5 + kind]
            keep = np.nonzero(scores >= self.SCORE_THRESHOLD)[0]
            if keep.size == 0:
                continue
            boxes = [
                [
                    float((centers[i, 0] - sizes[i, 0] / 2) / scale),
                    float((centers[i, 1] - sizes[i, 1] / 2) / scale),
                    float(sizes[i, 0] / scale),
                    float(sizes[i, 1] / scale),
                ]
                for i in keep
            ]
            chosen = cv2.dnn.NMSBoxes(
                boxes, [float(scores[i]) for i in keep], self.SCORE_THRESHOLD, self.NMS_THRESHOLD
            )
            for j in np.array(chosen).ravel():
                x, y, bw, bh = boxes[j]
                result.append(Detection(kind, x, y, x + bw, y + bh, float(scores[keep[j]])))
        return result


def pick_head_hands(
    detections: Sequence[Detection], pose: Optional[Pose], frame_width: int
) -> HeadHands:
    """
    The head of the player: the one with the nose of the pose in it (or nearest
    to it); without a pose, the biggest head, penalized by the distance from the
    middle. The hands: the two nearest to the head, within 4 head heights; the
    one on the right of the picture (not mirrored) is the left hand of the player,
    who faces the camera.
    """
    heads = [d for d in detections if d.kind == HEAD]
    hands = [d for d in detections if d.kind == HAND]
    if not heads:
        return HeadHands(None, None, None)
    nose = pose.seen(NOSE, 0.3) if pose is not None else None
    if nose is not None:
        head = min(heads, key=lambda d: (d.cx - nose.x) ** 2 + (d.cy - nose.y) ** 2)
    else:
        head = max(
            heads,
            key=lambda d: d.height * (1 - 0.5 * abs(d.cx / frame_width - 0.5) * 2),
        )
    near = [d for d in hands if np.hypot(d.cx - head.cx, d.cy - head.cy) <= 4 * head.height]
    near.sort(key=lambda d: np.hypot(d.cx - head.cx, d.cy - head.cy))
    left = right = None
    for hand in near[:2]:
        if hand.cx >= head.cx and left is None:
            left = hand
        elif hand.cx < head.cx and right is None:
            right = hand
    return HeadHands(head, left, right)
