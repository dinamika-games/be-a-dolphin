using System;
using System.Collections.Generic;

// NOTE (mristin):
// The files in core/ must not depend on Godot so that we can unit-test the
// vision outside of the engine. See tests/BeADolphin.Tests.

namespace BeADolphin.Vision
{
    /// <summary>The thresholds of the <see cref="HandMeter"/>, in the unit of the player (her head's height).</summary>
    /// <remarks>
    /// First guesses (2026-12-29): a child's shoulders are about two heads
    /// wide, so the stroke of the old pose meter (0.15 shoulder widths) is
    /// about 0.3 heads; the hands at the temples rise a little more than the
    /// shoulders in a superman. The jump asks for a big lift, the arms
    /// stretched up.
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

        /// <summary>The resting height is the lowest over this many seconds.</summary>
        public double RestWindow = 6.0;

        /// <summary>The swim line: both hands above it (this many heads above their rest) are a stroke...</summary>
        public float SwimLine = 0.4f;

        /// <summary>...and the next stroke counts once they fell back below this.</summary>
        public float SwimDown = 0.2f;

        /// <summary>The jump line: both hands above it are a leap...</summary>
        public float JumpLine = 1.0f;

        /// <summary>...and the next leap counts once they fell back below this.</summary>
        public float JumpDown = 0.7f;

        /// <summary>A lift held longer than this is no superman: the player lies at a new height.</summary>
        public double RebaselineAfter = 5.0;

        /// <summary>A change of the unit by this much means the player moved: rest anew.</summary>
        public float RebaselineUnitChange = 0.3f;

        /// <summary>A hand the detector missed still counts where it was for this many seconds.</summary>
        public double HandGrace = 0.4;

        /// <summary>A head the detector missed still counts where it was for this many seconds.</summary>
        public double HeadGrace = 0.5;

        /// <summary>
        /// Up by the hands (or the head), only they bring it down again, unless
        /// they were not seen for this many seconds.
        /// </summary>
        public double SourceTimeout = 1.0;

        /// <summary>The bank starts at this roll of the hands...</summary>
        public float BankEnter = 0.15f;

        /// <summary>...and stops below this one (hysteresis).</summary>
        public float BankExit = 0.10f;

        /// <summary>The roll at which the bank is full.</summary>
        public float BankFull = 0.5f;

        /// <summary>The 1€ filter of the lift and the roll (Casiez et al., 2012).</summary>
        public double MinCutoff = 1.5;

        public double Beta = 0.5;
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
            int playerCount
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
                    if (PlayerSplit.PlayerOf(detection.Box.CenterX, frameWidth, playerCount) != player)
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
    /// Count the strokes and the jumps of a player from her head and hands (the
    /// boxes of YOLOX), and read her bank from the tilt of her hands
    /// (DESIGN.md, section 11).
    /// </summary>
    /// <remarks>
    /// <para>
    /// The <see cref="Lift"/> is how far the <b>lower</b> hand rose above its
    /// resting height (the lowest over the last seconds), in the unit of the
    /// player (the median height of her last heads). The lower one, as both
    /// hands must be above a line: in a bank one hand stays down, so steering
    /// is never taken for a stroke.
    /// </para>
    /// <para>
    /// The <see cref="SwimLineY"/> and the <see cref="JumpLineY"/> which the
    /// camera panel draws are the very thresholds of the decision: the lift is
    /// at or above <see cref="HandSettings.SwimLine"/> exactly when the lower
    /// hand is at or above the swim line.
    /// </para>
    /// <para>
    /// A hand the detector missed counts where it was for
    /// <see cref="HandSettings.HandGrace"/>; without both hands, the head lifts
    /// instead (above its own rest, by the same thresholds), and the bank is 0.
    /// </para>
    /// <para>The instance is not thread-safe; use it from a single thread only.</para>
    /// </remarks>
    public sealed class HandMeter
    {
        public readonly HandSettings Settings;

        private readonly Queue<float> _heights = new();
        private readonly List<float> _sorted = new();
        private WindowMax _handRest;
        private WindowMax _headRest;
        private float _restUnit = float.NaN;
        private readonly OneEuroFilter _liftFilter;
        private readonly OneEuroFilter _rollFilter;
        private double _upSince = double.NaN;
        private bool _banking;
        private BoundingBox? _head;
        private BoundingBox? _left;
        private BoundingBox? _right;
        private double _headAt = double.NegativeInfinity;
        private double _leftAt = double.NegativeInfinity;
        private double _rightAt = double.NegativeInfinity;
        private bool _byHands;
        private bool _upByHands;
        private double _handsAt = double.NegativeInfinity;

        public HandMeter(HandSettings? settings = null)
        {
            Settings = settings ?? new HandSettings();
            _handRest = new WindowMax(Settings.RestWindow);
            _headRest = new WindowMax(Settings.RestWindow);
            _liftFilter = new OneEuroFilter(Settings.MinCutoff, Settings.Beta);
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

        /// <summary>
        /// The resting height of the lower hand (or of the head, before the
        /// hands were seen) in frame pixels; NaN before.
        /// </summary>
        public float RestY { get; private set; } = float.NaN;

        /// <summary>The swim line in frame pixels: both hands above it are a stroke; NaN before.</summary>
        public float SwimLineY => LineAt(Settings.SwimLine);

        /// <summary>The jump line in frame pixels: both hands above it are a leap; NaN before.</summary>
        public float JumpLineY => LineAt(Settings.JumpLine);

        /// <summary>Whether the lift comes from both hands now (else from the head).</summary>
        public bool ByHands => _byHands;

        /// <summary>How far the lower hand (or the head) rose above its rest, in units; NaN when not seen.</summary>
        public float Lift { get; private set; } = float.NaN;

        /// <summary>Whether both hands are above the swim line now (with hysteresis).</summary>
        public bool IsUp { get; private set; }

        /// <summary>Whether both hands are above the jump line now (with hysteresis).</summary>
        public bool IsHigh { get; private set; }

        /// <summary>How long the player has held the hands up, in seconds; 0 when down.</summary>
        public double Hold { get; private set; }

        /// <summary>How many strokes (both hands above the swim line) were counted.</summary>
        public int Strokes { get; private set; }

        /// <summary>How many jumps (both hands above the jump line) were counted.</summary>
        public int Jumps { get; private set; }

        /// <summary>The roll of the hands, filtered; NaN without both hands.</summary>
        public float Roll { get; private set; } = float.NaN;

        /// <summary>
        /// The bank in [-1, 1], with a dead zone; positive when the left hand is
        /// higher, which turns the dolphin to the right.
        /// </summary>
        public float Bank { get; private set; }

        private float LineAt(float line) =>
            float.IsNaN(RestY) || float.IsNaN(Unit) ? float.NaN : RestY - line * Unit;

        public void Reset()
        {
            _heights.Clear();
            _handRest = new WindowMax(Settings.RestWindow);
            _headRest = new WindowMax(Settings.RestWindow);
            _restUnit = float.NaN;
            _liftFilter.Reset();
            _rollFilter.Reset();
            _upSince = double.NaN;
            _banking = false;
            _head = _left = _right = null;
            _headAt = _leftAt = _rightAt = double.NegativeInfinity;
            _byHands = _upByHands = false;
            _handsAt = double.NegativeInfinity;
            Unit = RestY = Lift = Roll = float.NaN;
            IsUp = IsHigh = false;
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

        /// <summary>Observe what the detector saw of the player at the time <paramref name="t"/> (seconds).</summary>
        public void Observe(double t, HandSignals signals)
        {
            var s = Settings;
            var head = signals.Head is { } seen && AddHead(seen.Height) ? signals.Head : null;
            Keep(t, head, s.HeadGrace, ref _head, ref _headAt);
            Keep(t, signals.Left, s.HandGrace, ref _left, ref _leftAt);
            Keep(t, signals.Right, s.HandGrace, ref _right, ref _rightAt);

            bool hands = _left != null && _right != null;
            Lift = float.NaN;
            if (!float.IsNaN(Unit))
            {
                // A new rest when the player came closer or went away, or stayed
                // "lifted" for longer than any superman: she lies at a new height.
                bool moved = float.IsNaN(_restUnit) || Math.Abs(Unit - _restUnit) > s.RebaselineUnitChange * _restUnit;
                bool stuck = IsUp && t - _upSince > s.RebaselineAfter;
                if (moved || stuck)
                {
                    _handRest = new WindowMax(s.RestWindow);
                    _headRest = new WindowMax(s.RestWindow);
                    _restUnit = Unit;
                    IsUp = IsHigh = false;
                    _upSince = double.NaN;
                    _liftFilter.Reset();
                }

                float handRest = float.NaN;
                float handY = float.NaN;
                if (hands)
                {
                    handY = Math.Max(_left!.Value.CenterY, _right!.Value.CenterY);
                    handRest = _handRest.Add(t, handY);
                }
                else
                {
                    handRest = _handRest.Get(t);
                }

                float headRest = float.NaN;
                if (_head != null)
                {
                    headRest = _headRest.Add(t, _head.Value.CenterY);
                }

                // A switch between the hands and the head starts the filter anew:
                // their rests differ.
                if (hands != _byHands)
                {
                    _liftFilter.Reset();
                }

                _byHands = hands;
                RestY = !float.IsNaN(handRest) ? handRest : headRest;
                if (hands)
                {
                    Lift = (float)_liftFilter.Filter(t, (handRest - handY) / Unit);
                }
                else if (_head != null)
                {
                    Lift = (float)_liftFilter.Filter(t, (headRest - _head.Value.CenterY) / Unit);
                }
            }

            if (hands)
            {
                _handsAt = t;
            }

            // NOTE (mristin):
            // Only what lifted (the hands or the head) brings it down again: the
            // head lifts less than the hands (or not at all, when the player
            // only raises her arms), so a hand the detector lost for a while
            // must not end a superman and count it twice when it comes back.
            bool sameSource = !IsUp || hands == _upByHands;
            if (!sameSource && t - (_upByHands ? _handsAt : _headAt) > s.SourceTimeout)
            {
                IsUp = IsHigh = false;
                _upSince = double.NaN;
                sameSource = true;
            }

            if (!float.IsNaN(Lift) && sameSource)
            {
                if (!IsUp && Lift >= s.SwimLine)
                {
                    IsUp = true;
                    _upByHands = hands;
                    _upSince = t;
                    Strokes++;
                }
                else if (IsUp && Lift <= s.SwimDown)
                {
                    IsUp = false;
                    _upSince = double.NaN;
                }

                if (!IsHigh && IsUp && Lift >= s.JumpLine)
                {
                    IsHigh = true;
                    Jumps++;
                }
                else if (IsHigh && Lift <= s.JumpDown)
                {
                    IsHigh = false;
                }
            }

            Hold = IsUp ? t - _upSince : 0.0;

            float roll = float.NaN;
            if (hands)
            {
                var left = _left!.Value;
                var right = _right!.Value;
                float dx = left.CenterX - right.CenterX;
                float dy = left.CenterY - right.CenterY;
                float distance = MathF.Sqrt(dx * dx + dy * dy);
                roll = distance > 1f ? (right.CenterY - left.CenterY) / distance : float.NaN;
            }

            if (float.IsNaN(roll))
            {
                _rollFilter.Reset();
                Roll = float.NaN;
                _banking = false;
                Bank = 0f;
                return;
            }

            Roll = (float)_rollFilter.Filter(t, roll);
            float magnitude = Math.Abs(Roll);
            _banking = magnitude >= (_banking ? s.BankExit : s.BankEnter);
            Bank = _banking
                ? MathF.CopySign(Math.Clamp((magnitude - s.BankExit) / (s.BankFull - s.BankExit), 0f, 1f), Roll)
                : 0f;
        }
    }
}  // namespace BeADolphin.Vision
