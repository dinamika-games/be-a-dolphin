"""
Turn what the vision sees of a player lying on the belly into Mira's strokes,
speed and bank.

Two ways to read the body are compared side by side on the same frames:

* **pose** (RTMO/RTMPose): the lift of the *lower* shoulder, and the roll of
  the elbows (or of the shoulders, when an elbow is not seen);
* **head and hands** (YOLOX): the lift of the head, and the roll of the line
  between the hands, which rest at the temples.

For the pose, taking the lower of the two sides as the lift means that lifting one elbow to
steer is no stroke: in a superman both sides rise, in a bank one stays down
(found on the first recording, 2026-12-05).

For both, every other threshold is the same idea (DESIGN.md, section 5):

* the **unit** is the shoulder width (pose) or the head height (head and
  hands), the largest over the last 4 s (the guidelines, 6.7);
* the **lift** is how far the reference rose above its resting height, the
  lowest it was over the last few seconds, in units;
* a **stroke** counts when the lift rises above `stroke_up`, and the next one
  once it fell back below `stroke_down`;
* the **speed**: each stroke is a strong **kick** (`kick` of the full speed;
  half of it if it came sooner than `quick_interval` after the last, so that
  rushing gains nothing), and then Mira **glides**: the speed halves every
  `glide_half_life` seconds, but not while the player holds at the top (up to
  `max_hold`). So a few supermans are enough (DESIGN.md, section 5);
* the **bank** is the roll: the height difference of the pair (elbows,
  shoulders or hands) over its distance, so it needs no unit; positive when the
  left side is higher, which turns Mira to the right.

No OpenCV and no camera here, so that the replays and the tests can use it.
"""

import collections
import dataclasses
import math
from typing import Deque, Optional, Tuple

from vision import (
    LEFT_ELBOW,
    LEFT_SHOULDER,
    RIGHT_ELBOW,
    RIGHT_SHOULDER,
    Detection,
    HeadHands,
    Keypoint,
    Pose,
)

NAN = math.nan


@dataclasses.dataclass
class Settings:
    unit_window: float = 4.0
    rest_window: float = 6.0
    stroke_up: float = 0.15
    stroke_down: float = 0.07
    kick: float = 0.5
    quick_interval: float = 1.5
    glide_half_life: float = 8.0
    max_hold: float = 3.0
    rebaseline_after: float = 5.0
    rebaseline_unit_change: float = 0.3
    speed_tau: float = 0.3
    bank_enter: float = 0.15
    bank_exit: float = 0.10
    bank_full: float = 0.5
    min_cutoff: float = 1.5
    beta: float = 0.5


def pose_settings() -> Settings:
    # The shoulders rose 0.18-0.25 shoulder widths in the supermans of the first recording.
    return Settings(stroke_up=0.15, stroke_down=0.07)


def head_hands_settings() -> Settings:
    # The head rose 0.4-0.7 head heights in the supermans of the second recording
    # (more than the shoulders: the neck bends back, too).
    return Settings(stroke_up=0.3, stroke_down=0.12)


@dataclasses.dataclass(frozen=True)
class Signals:
    """What one frame gives the meters; NaN where it gives nothing."""

    width: float = NAN  # a measure of the unit, in pixels
    y: float = NAN  # the height to lift, in pixels (down is +)
    bank: float = NAN  # the roll, without a unit; positive when the left side is higher


def _roll(left: Keypoint | Detection, right: Keypoint | Detection) -> float:
    """The height difference over the distance; positive when the left one is higher."""
    lx, ly = (left.x, left.y) if isinstance(left, Keypoint) else (left.cx, left.cy)
    rx, ry = (right.x, right.y) if isinstance(right, Keypoint) else (right.cx, right.cy)
    distance = math.hypot(lx - rx, ly - ry)
    return (ry - ly) / distance if distance > 1.0 else NAN


class FromPose:
    """The signals of the pose: the shoulders and the elbows."""

    THRESHOLD = 0.3
    #: Shoulders closer than this (in the unit) are a glitch of the tracker (seen at 13.4 s).
    MIN_SHOULDERS = 0.4

    def read(self, pose: Optional[Pose], unit: float) -> Signals:
        if pose is None:
            return Signals()
        ls, rs = pose.seen(LEFT_SHOULDER, self.THRESHOLD), pose.seen(RIGHT_SHOULDER, self.THRESHOLD)
        if ls is None or rs is None:
            return Signals()
        width = math.hypot(ls.x - rs.x, ls.y - rs.y)
        if not math.isnan(unit) and width < self.MIN_SHOULDERS * unit:
            return Signals()
        le, re = pose.seen(LEFT_ELBOW, self.THRESHOLD), pose.seen(RIGHT_ELBOW, self.THRESHOLD)
        bank = _roll(le, re) if le and re else _roll(ls, rs)
        return Signals(width=width, y=max(ls.y, rs.y), bank=bank)


class FromHeadHands:
    """
    The signals of YOLOX: the lift of the head, and the roll of the hands.

    On the second recording (2026-12-05), YOLOX found the head in every frame,
    but the hands at the temples in only 38% of the frames (both in 12%), so the
    lift comes from the head alone, and the hands give only the bank. A head box
    much bigger or smaller than the recent ones is a mistake (boxes of 3 times
    the size showed up) and is skipped.
    """

    HISTORY = 30
    MAX_RATIO = 1.6

    def __init__(self) -> None:
        self._heights: Deque[float] = collections.deque(maxlen=self.HISTORY)

    def read(self, parts: Optional[HeadHands], unit: float) -> Signals:
        if parts is None or parts.head is None:
            return Signals()
        head = parts.head
        self._heights.append(head.height)
        median = sorted(self._heights)[len(self._heights) // 2]
        if not median / self.MAX_RATIO <= head.height <= median * self.MAX_RATIO:
            return Signals()
        left, right = parts.left_hand, parts.right_hand
        bank = _roll(left, right) if left and right else NAN
        return Signals(width=median, y=head.cy, bank=bank)


class OneEuro:
    """The 1€ filter (Casiez et al., 2012), here on values in units."""

    def __init__(self, min_cutoff: float, beta: float, d_cutoff: float = 1.0) -> None:
        self.min_cutoff, self.beta, self.d_cutoff = min_cutoff, beta, d_cutoff
        self._x: Optional[float] = None
        self._dx = 0.0
        self._t = 0.0

    @staticmethod
    def _alpha(cutoff: float, dt: float) -> float:
        tau = 1.0 / (2 * math.pi * cutoff)
        return 1.0 / (1.0 + tau / dt)

    def __call__(self, t: float, x: float) -> float:
        if self._x is None or t <= self._t:
            self._x, self._t = x, t
            return x
        dt = t - self._t
        dx = (x - self._x) / dt
        self._dx += self._alpha(self.d_cutoff, dt) * (dx - self._dx)
        cutoff = self.min_cutoff + self.beta * abs(self._dx)
        self._x += self._alpha(cutoff, dt) * (x - self._x)
        self._t = t
        return self._x


class WindowMax:
    """The maximum of the values over the last `window` seconds (a monotonic deque)."""

    def __init__(self, window: float) -> None:
        self.window = window
        self._items: Deque[Tuple[float, float]] = collections.deque()

    def add(self, t: float, value: float) -> float:
        while self._items and self._items[-1][1] <= value:
            self._items.pop()
        self._items.append((t, value))
        return self.get(t)

    def get(self, t: float) -> float:
        while self._items and self._items[0][0] < t - self.window:
            self._items.popleft()
        return self._items[0][1] if self._items else NAN


@dataclasses.dataclass
class Reading:
    """What the meters read from one frame; NaN where there was nothing to read."""

    t: float
    unit: float = NAN
    reference_y: float = NAN
    rest_y: float = NAN
    lift: float = NAN
    up: bool = False
    stroke: bool = False
    strokes: int = 0
    hold: float = 0.0
    period: float = NAN
    target_speed: float = 0.0
    speed: float = 0.0
    bank_raw: float = NAN
    bank: float = 0.0

    @property
    def gait(self) -> str:
        if self.speed < 0.05:
            return "drift"
        if self.speed < 0.6:
            return "cruise"
        if self.speed < 0.9:
            return "swift"
        return "porpoise"


class Meters:
    def __init__(self, settings: Settings) -> None:
        self.s = settings
        self._unit = WindowMax(settings.unit_window)
        self._rest = WindowMax(settings.rest_window)
        self._rest_unit = NAN  # the unit when the rest was last set from scratch
        self._lift_filter = OneEuro(settings.min_cutoff, settings.beta)
        self._bank_filter = OneEuro(settings.min_cutoff, settings.beta)
        self._up = False
        self._strokes = 0
        self._last_stroke: Optional[float] = None
        self._period = NAN
        self._hold_start: Optional[float] = None
        self._target = 0.0
        self._speed = 0.0
        self._t: Optional[float] = None
        self._banking = False

    @property
    def unit(self) -> float:
        return self._unit.get(self._t) if self._t is not None else NAN

    def reset(self) -> None:
        self.__init__(self.s)  # type: ignore[misc]

    def step(self, t: float, signals: Signals) -> Reading:
        s = self.s
        dt = 0.0 if self._t is None else max(0.0, t - self._t)
        self._t = t
        r = Reading(t=t)

        r.unit = self._unit.add(t, signals.width) if signals.width > 1.0 else self._unit.get(t)
        if not math.isnan(r.unit) and not math.isnan(signals.y):
            # A new rest when the player came closer or went away (the unit changed a lot),
            # or stayed "lifted" for longer than any superman: she lies at a new height.
            moved = math.isnan(self._rest_unit) or (
                abs(r.unit - self._rest_unit) > s.rebaseline_unit_change * self._rest_unit
            )
            stuck = (
                self._up
                and self._hold_start is not None
                and t - self._hold_start > s.rebaseline_after
            )
            if moved or stuck:
                self._rest = WindowMax(s.rest_window)
                self._rest_unit = r.unit
                self._up = False
                self._hold_start = None
            r.reference_y = signals.y
            r.rest_y = self._rest.add(t, signals.y)  # down is +y: the lowest is the largest
            r.lift = self._lift_filter(t, (r.rest_y - signals.y) / r.unit)
        if not math.isnan(signals.bank):
            r.bank_raw = self._bank_filter(t, signals.bank)

        # Strokes, with hysteresis.
        if not math.isnan(r.lift):
            if not self._up and r.lift >= s.stroke_up:
                self._up = True
                self._strokes += 1
                r.stroke = True
                quick = self._last_stroke is not None and t - self._last_stroke < s.quick_interval
                if self._last_stroke is not None:
                    self._period = t - self._last_stroke
                self._target = min(1.0, self._target + s.kick * (0.5 if quick else 1.0))
                self._last_stroke = t
                self._hold_start = t
            elif self._up and r.lift <= s.stroke_down:
                self._up = False
                self._hold_start = None
        if self._up and self._hold_start is not None:
            r.hold = t - self._hold_start
        r.up = self._up
        r.strokes = self._strokes
        r.period = self._period

        # The speed: the kicks, then the glide (not while holding at the top).
        holding = self._up and r.hold <= s.max_hold
        if dt > 0 and not holding:
            self._target *= 0.5 ** (dt / s.glide_half_life)
        r.target_speed = self._target
        if dt > 0:
            self._speed += (self._target - self._speed) * (1 - math.exp(-dt / s.speed_tau))
        r.speed = self._speed

        # The bank, with a dead zone and hysteresis.
        if not math.isnan(r.bank_raw):
            magnitude = abs(r.bank_raw)
            self._banking = magnitude >= (s.bank_exit if self._banking else s.bank_enter)
            if self._banking:
                amount = (magnitude - s.bank_exit) / (s.bank_full - s.bank_exit)
                r.bank = math.copysign(min(1.0, max(0.0, amount)), r.bank_raw)
        else:
            self._banking = False
        return r
