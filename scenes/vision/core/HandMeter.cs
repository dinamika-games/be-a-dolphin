using System;
using System.Collections.Generic;

// NOTE (mristin):
// The files in core/ must not depend on Godot so that we can unit-test the
// vision outside of the engine. See tests/BeADolphin.Tests.

namespace BeADolphin.Vision
{
    /// <summary>The thresholds of the <see cref="HandMeter"/>.</summary>
    /// <remarks>
    /// The lines for the head stand still in the picture, at a part of its
    /// height (0 top, 1 bottom): the player moves, or tilts the screen, until
    /// her resting head is below the swim band. The hands are measured from the
    /// head, in the unit of the player (her head's height).
    /// </remarks>
    public sealed class HandSettings
    {
        /// <summary>The unit is the median height of this many last heads.</summary>
        public int HeadHistory = 30;

        /// <summary>
        /// A head this many times taller or smaller than the median is a mistake
        /// of the detector (boxes of 3 times the size showed up in the movement
        /// test), and is skipped.
        /// </summary>
        public float MaxHeadRatio = 1.6f;

        /// <summary>
        /// The swim line is a thick band: the head must go all the way through it, from
        /// below to above and back, so that only long movements of the neck swim (short,
        /// jerky ones did, and strained it: on the logs of 2026-12-30, half of them were
        /// shorter than 0.08 of the picture). This is its middle, a part of the picture's
        /// height...
        /// </summary>
        public float BandMiddle = 0.49f;

        /// <summary>...it is this thick, in units (a player far away moves less in the picture)...</summary>
        public float BandUnits = 0.5f;

        /// <summary>...but at least and at most this much of the picture's height.</summary>
        public float BandLeast = 0.09f;

        public float BandMost = 0.19f;

        /// <summary>The jump line: the middle of the head above it is a leap...</summary>
        public float JumpLine = 0.28f;

        /// <summary>...and the next leap counts once it is back below this.</summary>
        public float JumpDown = 0.33f;

        /// <summary>
        /// <see cref="HandMeter.HeadSpeed"/>, for the log only, is the mean over this many seconds.
        /// </summary>
        public double SpeedWindow = 2.5;

        /// <summary>
        /// The height of the head at rest, and how thick the band is, follow the head
        /// this slowly (seconds). (Half a band above or below its rest, the tail is all
        /// the way up or down.)
        /// </summary>
        public double RestTime = 4.0;

        /// <summary>Going through the band less often than this (times a second) is no effort...</summary>
        public double PassesLeast = 0.25;

        /// <summary>...and this often is the full effort: up and down in 2.5 seconds.</summary>
        public double PassesFull = 0.8;

        /// <summary>The first time after a rest counts as if they came this often.</summary>
        public double PassesFirst = 0.4;

        /// <summary>
        /// A hand steers once its middle is at most this far below the middle of
        /// the head (in units)...
        /// </summary>
        public float HandUp = 0.25f;

        /// <summary>...and until it is farther below than this (hysteresis).</summary>
        public float HandDown = 0.45f;

        /// <summary>It steers fully this far below the middle of the head (negative: above it).</summary>
        public float HandFull = -0.25f;

        /// <summary>How much a hand that just started to steer steers.</summary>
        public float LeastBank = 0.4f;

        /// <summary>A hand the detector missed still counts where it was for this many seconds.</summary>
        public double HandGrace = 0.7;

        /// <summary>A head the detector missed still counts where it was for this many seconds.</summary>
        public double HeadGrace = 0.5;

        /// <summary>Both hands up: the bank starts at this roll of the hands...</summary>
        public float BankEnter = 0.15f;

        /// <summary>...and stops below this one (hysteresis).</summary>
        public float BankExit = 0.10f;

        /// <summary>The roll at which the bank is full.</summary>
        public float BankFull = 0.5f;

        /// <summary>The 1€ filter of the heights of the hands and the roll (Casiez et al., 2012).</summary>
        public double MinCutoff = 1.5;

        public double Beta = 0.5;

        /// <summary>
        /// The same for the height of the head, which is in picture heights (about 5 heads);
        /// quicker, since the tail of the dolphin follows it.
        /// </summary>
        public double HeadMinCutoff = 3.0;

        public double HeadBeta = 2.5;
    }

    /// <summary>
    /// What the detector saw of one player in a frame, in frame pixels (not
    /// mirrored); null where it saw nothing.
    /// </summary>
    /// <remarks>
    /// The left hand is the player's own left: she faces the camera, so it is
    /// on the right of the (not mirrored) frame.
    /// </remarks>
    public readonly struct HandSignals
    {
        public readonly BoundingBox? Head;
        public readonly BoundingBox? Left;
        public readonly BoundingBox? Right;

        public HandSignals(BoundingBox? head, BoundingBox? left, BoundingBox? right)
        {
            Head = head;
            Left = left;
            Right = right;
        }

        public static readonly HandSignals None = new(null, null, null);

        public bool IsEmpty => Head == null && Left == null && Right == null;
    }

    /// <summary>Give each player their head and hands among the detections of a frame.</summary>
    public static class HandAssignment
    {
        /// <summary>A hand belongs to a head at most this many head heights away.</summary>
        public const float Reach = 4.0f;

        /// <summary>A hand is new only from this score on...</summary>
        public const float NewHandScore = 0.35f;

        /// <summary>
        /// ...but a weaker one (a blurred hand, a hand half hidden) goes on this
        /// near, in head heights, to where a hand was just seen.
        /// </summary>
        public const float SameHand = 1.0f;

        /// <summary>A hand which overlaps the head this much is the face, mistaken for one.</summary>
        public const float FaceOverlap = 0.3f;

        private static bool IsNear(BoundingBox box, BoundingBox? before, float reach) =>
            before is { } b && MathF.Abs(box.CenterX - b.CenterX) < reach && MathF.Abs(box.CenterY - b.CenterY) < reach;

        /// <summary>
        /// Pick the player's head in their half of the frame (or anywhere, with
        /// one player): the largest, preferring the one near the middle of the
        /// half; then the nearest hand on each side of it. Without a head, the
        /// two most likely hands of the half, split by their order.
        /// </summary>
        public static HandSignals Assign(
            IReadOnlyList<Detection> heads,
            IReadOnlyList<Detection> hands,
            int frameWidth,
            int player,
            int playerCount,
            BoundingBox? leftBefore = null,
            BoundingBox? rightBefore = null
        )
        {
            BoundingBox? head = null;
            float best = float.NegativeInfinity;
            float middle = PlayerSplit.MiddleOf(player, playerCount) * frameWidth;
            foreach (var detection in heads)
            {
                var box = detection.Box;
                if (PlayerSplit.PlayerOf(box.CenterX, frameWidth, playerCount) != player)
                {
                    continue;
                }

                // NOTE (mristin):
                // As PlayerSelection: a parent next to the child does not steal the dolphin.
                float offCenter = MathF.Abs(box.CenterX - middle) / frameWidth;
                float score = box.Height * (1f - 0.5f * offCenter);
                if (score > best)
                {
                    best = score;
                    head = box;
                }
            }

            if (head == null)
            {
                Detection? first = null;
                Detection? second = null;
                foreach (var detection in hands)
                {
                    if (detection.Score < NewHandScore
                        || PlayerSplit.PlayerOf(detection.Box.CenterX, frameWidth, playerCount) != player)
                    {
                        continue;
                    }

                    if (first == null || detection.Score > first.Value.Score)
                    {
                        second = first;
                        first = detection;
                    }
                    else if (second == null || detection.Score > second.Value.Score)
                    {
                        second = detection;
                    }
                }

                if (first == null)
                {
                    return HandSignals.None;
                }

                if (second == null)
                {
                    // One hand and no head: which hand it is, nobody can tell.
                    return HandSignals.None;
                }

                var a = first.Value.Box;
                var b = second.Value.Box;
                return a.CenterX > b.CenterX ? new HandSignals(null, a, b) : new HandSignals(null, b, a);
            }

            var h = head.Value;
            float reach = Reach * Math.Max(1f, h.Height);
            BoundingBox? left = null;
            BoundingBox? right = null;
            float leftDistance = float.PositiveInfinity;
            float rightDistance = float.PositiveInfinity;
            foreach (var detection in hands)
            {
                var box = detection.Box;
                if (PlayerSplit.PlayerOf(box.CenterX, frameWidth, playerCount) != player)
                {
                    continue;
                }

                float near = SameHand * h.Height;
                if (detection.Score < NewHandScore && !IsNear(box, leftBefore, near) && !IsNear(box, rightBefore, near))
                {
                    continue;
                }

                if (BoundingBox.IntersectionOverUnion(box, h) > FaceOverlap)
                {
                    continue;
                }

                float dx = box.CenterX - h.CenterX;
                float dy = box.CenterY - h.CenterY;
                float distance = MathF.Sqrt(dx * dx + dy * dy);
                if (distance > reach)
                {
                    continue;
                }

                if (dx >= 0f && distance < leftDistance)
                {
                    leftDistance = distance;
                    left = box;
                }
                else if (dx < 0f && distance < rightDistance)
                {
                    rightDistance = distance;
                    right = box;
                }
            }

            return new HandSignals(head, left, right);
        }
    }

    /// <summary>
    /// Count the strokes and the jumps of a player from her head, and read her
    /// bank from her hands (the boxes of YOLOX; DESIGN.md, section 11).
    /// </summary>
    /// <remarks>
    /// <para>
    /// The head swims: the more often it goes all the way through the swim band, up
    /// and down, the more <see cref="Effort"/>; a movement which turns back within the
    /// band counts for nothing. Coming out above it is also a stroke (which catches,
    /// tags), above the jump line a leap. The camera panel draws the band and the line:
    /// they are the very thresholds of the decision.
    /// </para>
    /// <para>
    /// The hands steer: a hand at the height of the head tips the dolphin
    /// over to the other side, as a wing: the right hand up turns left. The
    /// other one rests on the floor, where the detector often misses it; so a
    /// hand not seen counts as resting. With both hands up, the tilt between
    /// them steers, away from the higher one.
    /// </para>
    /// <para>The instance is not thread-safe; use it from a single thread only.</para>
    /// </remarks>
    public sealed class HandMeter
    {
        public readonly HandSettings Settings;

        private readonly Queue<float> _heights = new();
        private readonly List<float> _sorted = new();
        private readonly OneEuroFilter _headFilter;
        private readonly OneEuroFilter _leftFilter;
        private readonly OneEuroFilter _rightFilter;
        private readonly OneEuroFilter _rollFilter;
        private readonly Queue<(double T, float Way)> _moves = new();
        private readonly List<double> _passes = new();
        private float _restY = float.NaN;
        private float _lastHeadY = float.NaN;
        private double _lastHeadT = double.NaN;
        private double _upSince = double.NaN;
        private bool _tilted;
        private BoundingBox? _head;
        private BoundingBox? _left;
        private BoundingBox? _right;
        private double _headAt = double.NegativeInfinity;
        private double _leftAt = double.NegativeInfinity;
        private double _rightAt = double.NegativeInfinity;

        public HandMeter(HandSettings? settings = null)
        {
            Settings = settings ?? new HandSettings();
            Band = Settings.BandMost;
            _headFilter = new OneEuroFilter(Settings.HeadMinCutoff, Settings.HeadBeta);
            _leftFilter = new OneEuroFilter(Settings.MinCutoff, Settings.Beta);
            _rightFilter = new OneEuroFilter(Settings.MinCutoff, Settings.Beta);
            _rollFilter = new OneEuroFilter(Settings.MinCutoff, Settings.Beta);
        }

        /// <summary>The head of the player (seen lately), in frame pixels; null if none.</summary>
        public BoundingBox? Head => _head;

        /// <summary>The player's left hand (seen lately), in frame pixels; null if none.</summary>
        public BoundingBox? Left => _left;

        /// <summary>The player's right hand (seen lately), in frame pixels; null if none.</summary>
        public BoundingBox? Right => _right;

        /// <summary>The unit of the player (the median height of her head) in frame pixels; NaN before.</summary>
        public float Unit { get; private set; } = float.NaN;

        /// <summary>The middle of the head, as a part of the picture's height (0 top); NaN when not seen.</summary>
        public float HeadY { get; private set; } = float.NaN;

        /// <summary>How fast the head goes up and down, in units per second (a mean, see the settings).</summary>
        public float HeadSpeed { get; private set; }

        /// <summary>How thick the swim band is, as a part of the picture's height.</summary>
        public float Band { get; private set; }

        /// <summary>The upper edge of the swim band, as a part of the picture's height (0 top).</summary>
        public float BandTop => Settings.BandMiddle - 0.5f * Band;

        /// <summary>The lower edge of the swim band.</summary>
        public float BandBottom => Settings.BandMiddle + 0.5f * Band;

        /// <summary>How hard she swims, in [0, 1]: how often the head goes through the band.</summary>
        public float Effort { get; private set; }

        /// <summary>
        /// How high the head is now against where it was in the last seconds, in
        /// [-1, 1] (positive: up); 0 when not seen. The tail of the dolphin follows it.
        /// </summary>
        public float HeadLift { get; private set; }

        /// <summary>How far the left hand is below the middle of the head, in units; NaN when not seen.</summary>
        public float LeftDrop { get; private set; } = float.NaN;

        /// <summary>How far the right hand is below the middle of the head, in units; NaN when not seen.</summary>
        public float RightDrop { get; private set; } = float.NaN;

        /// <summary>Whether the left hand is at the height of the head (with hysteresis).</summary>
        public bool LeftUp { get; private set; }

        /// <summary>Whether the right hand is at the height of the head (with hysteresis).</summary>
        public bool RightUp { get; private set; }

        /// <summary>Whether the head came out above the swim band, and is not yet back below it.</summary>
        public bool IsUp { get; private set; }

        /// <summary>Whether the head is above the jump line now (with hysteresis).</summary>
        public bool IsHigh { get; private set; }

        /// <summary>How long the player has held the head up, in seconds; 0 when down.</summary>
        public double Hold { get; private set; }

        /// <summary>How many strokes (the head through the swim band, upwards) were counted.</summary>
        public int Strokes { get; private set; }

        /// <summary>How many jumps (the head above the jump line) were counted.</summary>
        public int Jumps { get; private set; }

        /// <summary>The roll of the hands, filtered, positive with the right hand higher; NaN without both.</summary>
        public float Roll { get; private set; } = float.NaN;

        /// <summary>The bank in [-1, 1]; positive turns the dolphin to the right.</summary>
        public float Bank { get; private set; }

        public void Reset()
        {
            _heights.Clear();
            _moves.Clear();
            _passes.Clear();
            Band = Settings.BandMost;
            _lastHeadY = float.NaN;
            _lastHeadT = double.NaN;
            _restY = float.NaN;
            HeadSpeed = Effort = HeadLift = 0f;
            _headFilter.Reset();
            _leftFilter.Reset();
            _rightFilter.Reset();
            _rollFilter.Reset();
            _upSince = double.NaN;
            _head = _left = _right = null;
            _headAt = _leftAt = _rightAt = double.NegativeInfinity;
            Unit = HeadY = LeftDrop = RightDrop = Roll = float.NaN;
            _tilted = LeftUp = RightUp = IsUp = IsHigh = false;
            Hold = 0;
            Bank = 0f;
        }

        private static void Keep(double t, BoundingBox? seen, double grace, ref BoundingBox? kept, ref double at)
        {
            if (seen != null)
            {
                kept = seen;
                at = t;
            }
            else if (t - at > grace)
            {
                kept = null;
            }
        }

        /// <summary>Add the height of a head seen; return false if it is a mistake of the detector.</summary>
        private bool AddHead(float height)
        {
            if (height <= 1f)
            {
                return false;
            }

            _heights.Enqueue(height);
            while (_heights.Count > Settings.HeadHistory)
            {
                _heights.Dequeue();
            }

            _sorted.Clear();
            _sorted.AddRange(_heights);
            _sorted.Sort();
            Unit = _sorted[_sorted.Count / 2];
            return height >= Unit / Settings.MaxHeadRatio && height <= Unit * Settings.MaxHeadRatio;
        }

        /// <summary>
        /// Observe what the detector saw of the player at the time
        /// <paramref name="t"/> (seconds) in a frame of that height (pixels).
        /// </summary>
        public void Observe(double t, HandSignals signals, int frameHeight)
        {
            var s = Settings;
            var head = signals.Head is { } seen && AddHead(seen.Height) ? signals.Head : null;
            Keep(t, head, s.HeadGrace, ref _head, ref _headAt);
            Keep(t, signals.Left, s.HandGrace, ref _left, ref _leftAt);
            Keep(t, signals.Right, s.HandGrace, ref _right, ref _rightAt);

            ObserveHead(t, frameHeight);
            ObserveEffort(t, frameHeight);
            Hold = IsUp ? t - _upSince : 0.0;

            LeftDrop = Drop(t, _left, _leftFilter);
            RightDrop = Drop(t, _right, _rightFilter);
            LeftUp = !float.IsNaN(LeftDrop) && LeftDrop <= (LeftUp ? s.HandDown : s.HandUp);
            RightUp = !float.IsNaN(RightDrop) && RightDrop <= (RightUp ? s.HandDown : s.HandUp);
            Roll = ReadRoll(t);
            Bank = ReadBank();
        }

        private void ObserveHead(double t, int frameHeight)
        {
            var s = Settings;
            if (_head == null)
            {
                // Out of the picture: she is down.
                HeadY = float.NaN;
                _headFilter.Reset();
                IsUp = IsHigh = false;
                _upSince = double.NaN;
                return;
            }

            HeadY = (float)_headFilter.Filter(t, _head.Value.CenterY / frameHeight);
            float band = Math.Clamp(s.BandUnits * Unit / frameHeight, s.BandLeast, s.BandMost);
            double dt = double.IsNaN(_lastHeadT) ? 0.0 : t - _lastHeadT;
            Band = float.IsNaN(_lastHeadY) ? band : Band + (band - Band) * (float)(1.0 - Math.Exp(-dt / s.RestTime));
            if (!IsUp && HeadY <= BandTop)
            {
                IsUp = true;
                _upSince = t;
                Strokes++;
                _passes.Add(t);
            }
            else if (IsUp && HeadY >= BandBottom)
            {
                IsUp = false;
                _upSince = double.NaN;
                _passes.Add(t);
            }

            if (!IsHigh && HeadY <= s.JumpLine)
            {
                IsHigh = true;
                Jumps++;
            }
            else if (IsHigh && HeadY >= s.JumpDown)
            {
                IsHigh = false;
            }
        }

        /// <summary>
        /// The effort by how often the head went through the band lately, and how long ago;
        /// the lift; and the mean speed of the head over the window, for the log.
        /// </summary>
        private void ObserveEffort(double t, int frameHeight)
        {
            var s = Settings;
            if (!float.IsNaN(HeadY) && !float.IsNaN(_lastHeadY) && t - _lastHeadT < s.HeadGrace && Unit > 0f)
            {
                _moves.Enqueue((t, Math.Abs(HeadY - _lastHeadY) * frameHeight / Unit));
            }

            if (float.IsNaN(HeadY) || Unit <= 0f)
            {
                HeadLift = 0f;
                _restY = float.NaN;
            }
            else
            {
                double dt = double.IsNaN(_lastHeadT) ? 0.0 : t - _lastHeadT;
                _restY = float.IsNaN(_restY)
                    ? HeadY
                    : _restY + (HeadY - _restY) * (float)(1.0 - Math.Exp(-dt / s.RestTime));
                HeadLift = Math.Clamp((_restY - HeadY) / (0.5f * Band), -1f, 1f);
            }

            _lastHeadY = HeadY;
            _lastHeadT = t;
            while (_moves.Count > 0 && t - _moves.Peek().T > s.SpeedWindow)
            {
                _moves.Dequeue();
            }

            float way = 0f;
            foreach (var move in _moves)
            {
                way += move.Way;
            }

            HeadSpeed = way / (float)s.SpeedWindow;
            Effort = ReadEffort(t);
        }

        private float ReadEffort(double t)
        {
            var s = Settings;
            if (_passes.Count > 0 && t - _passes[^1] > 1.0 / s.PassesLeast)
            {
                _passes.Clear();
            }

            if (_passes.Count == 0)
            {
                return 0f;
            }

            // The mean of an up and a down, since one may be quicker than the other.
            while (_passes.Count > 3)
            {
                _passes.RemoveAt(0);
            }

            double apart = _passes.Count < 2
                ? 1.0 / s.PassesFirst
                : (_passes[^1] - _passes[0]) / (_passes.Count - 1);
            double often = 1.0 / Math.Max(Math.Max(apart, t - _passes[^1]), 0.01);
            return (float)Math.Clamp((often - s.PassesLeast) / (s.PassesFull - s.PassesLeast), 0.0, 1.0);
        }

        private float Drop(double t, BoundingBox? hand, OneEuroFilter filter)
        {
            if (hand == null || _head == null || float.IsNaN(Unit))
            {
                filter.Reset();
                return float.NaN;
            }

            return (float)filter.Filter(t, (hand.Value.CenterY - _head.Value.CenterY) / Unit);
        }

        private float ReadRoll(double t)
        {
            if (_left == null || _right == null)
            {
                _rollFilter.Reset();
                return float.NaN;
            }

            float dx = _left.Value.CenterX - _right.Value.CenterX;
            float dy = _left.Value.CenterY - _right.Value.CenterY;
            float distance = MathF.Sqrt(dx * dx + dy * dy);
            return distance > 1f ? (float)_rollFilter.Filter(t, dy / distance) : float.NaN;
        }

        private float ReadBank()
        {
            var s = Settings;
            if (LeftUp && RightUp && !float.IsNaN(Roll))
            {
                float magnitude = Math.Abs(Roll);
                _tilted = magnitude >= (_tilted ? s.BankExit : s.BankEnter);
                return _tilted
                    ? MathF.CopySign(Math.Clamp((magnitude - s.BankExit) / (s.BankFull - s.BankExit), 0f, 1f), -Roll)
                    : 0f;
            }

            _tilted = false;
            if (LeftUp == RightUp)
            {
                return 0f;
            }

            float drop = LeftUp ? LeftDrop : RightDrop;
            float share = Math.Clamp((s.HandUp - drop) / (s.HandUp - s.HandFull), 0f, 1f);
            float bank = s.LeastBank + (1f - s.LeastBank) * share;
            return LeftUp ? bank : -bank;
        }
    }
}  // namespace BeADolphin.Vision
