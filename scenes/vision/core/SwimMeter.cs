using System;
using System.Collections.Generic;

// NOTE (mristin):
// The files in core/ must not depend on Godot so that we can unit-test the
// vision outside of the engine. See tests/BeADolphin.Tests.

namespace BeADolphin.Vision
{
    /// <summary>The thresholds of the <see cref="SwimMeter"/>, in the unit of the player.</summary>
    /// <remarks>
    /// The first values come from the movement test (dev/movement/, DESIGN.md
    /// section 17): the shoulders rose 0.18-0.25 shoulder widths in a superman,
    /// and the roll of the shoulders and the elbows reached 0.5 in a bank.
    /// </remarks>
    public sealed class SwimSettings
    {
        /// <summary>The unit is the widest shoulders over this many seconds.</summary>
        public double UnitWindow = 4.0;

        /// <summary>The resting height is the lowest over this many seconds.</summary>
        public double RestWindow = 6.0;

        /// <summary>A stroke counts when the lift rises above this...</summary>
        public float StrokeUp = 0.15f;

        /// <summary>...and the next one once it fell back below this.</summary>
        public float StrokeDown = 0.07f;

        /// <summary>A lift held longer than this is no superman: the player lies at a new height.</summary>
        public double RebaselineAfter = 5.0;

        /// <summary>A change of the unit by this much means the player moved: rest anew.</summary>
        public float RebaselineUnitChange = 0.3f;

        /// <summary>Shoulders closer than this (in units) are a glitch of the tracker.</summary>
        public float MinShoulders = 0.4f;

        /// <summary>The bank starts at this roll...</summary>
        public float BankEnter = 0.15f;

        /// <summary>...and stops below this one (hysteresis).</summary>
        public float BankExit = 0.10f;

        /// <summary>The roll at which the bank is full.</summary>
        public float BankFull = 0.5f;

        /// <summary>The 1€ filter of the lift and the roll (Casiez et al., 2012).</summary>
        public double MinCutoff = 1.5;

        public double Beta = 0.5;
    }

    /// <summary>What one pose gives the meter; NaN where it gives nothing.</summary>
    public readonly struct SwimSignals
    {
        /// <summary>The width of the shoulders, in frame pixels.</summary>
        public readonly float Width;

        /// <summary>The height of the lower shoulder, in frame pixels (down is +).</summary>
        public readonly float Y;

        /// <summary>
        /// The roll: the height difference of the elbows (or the shoulders) over
        /// their distance, without a unit; positive when the left side of the
        /// body is higher.
        /// </summary>
        public readonly float Roll;

        public SwimSignals(float width, float y, float roll)
        {
            Width = width;
            Y = y;
            Roll = roll;
        }

        public static readonly SwimSignals None = new(float.NaN, float.NaN, float.NaN);

        /// <summary>Read the signals of a pose; <paramref name="unit"/> may be NaN before the first.</summary>
        /// <remarks>
        /// The lift is that of the <b>lower</b> shoulder: in a superman both
        /// sides rise, in a bank (steering) one stays down, so steering is never
        /// taken for a superman (found on the first recording).
        /// </remarks>
        public static SwimSignals FromPose(Pose? pose, float unit, float threshold, float minShoulders)
        {
            if (pose == null
                || !pose.Has(BodyPart.LeftShoulder, threshold)
                || !pose.Has(BodyPart.RightShoulder, threshold))
            {
                return None;
            }

            var ls = pose[BodyPart.LeftShoulder];
            var rs = pose[BodyPart.RightShoulder];
            float width = Distance(ls, rs);
            if (width <= 1f || (!float.IsNaN(unit) && width < minShoulders * unit))
            {
                return None;
            }

            float roll = pose.Has(BodyPart.LeftElbow, threshold) && pose.Has(BodyPart.RightElbow, threshold)
                ? RollOf(pose[BodyPart.LeftElbow], pose[BodyPart.RightElbow])
                : RollOf(ls, rs);
            return new SwimSignals(width, Math.Max(ls.Y, rs.Y), roll);
        }

        private static float Distance(Keypoint a, Keypoint b) =>
            MathF.Sqrt((a.X - b.X) * (a.X - b.X) + (a.Y - b.Y) * (a.Y - b.Y));

        private static float RollOf(Keypoint left, Keypoint right)
        {
            float distance = Distance(left, right);
            return distance > 1f ? (right.Y - left.Y) / distance : float.NaN;
        }
    }

    /// <summary>The 1€ filter (Casiez et al., CHI 2012): little jitter when slow, little lag when fast.</summary>
    public sealed class OneEuroFilter
    {
        private readonly double _minCutoff;
        private readonly double _beta;
        private readonly double _dCutoff;
        private double _x = double.NaN;
        private double _dx;
        private double _t;

        public OneEuroFilter(double minCutoff, double beta, double dCutoff = 1.0)
        {
            _minCutoff = minCutoff;
            _beta = beta;
            _dCutoff = dCutoff;
        }

        private static double Alpha(double cutoff, double dt)
        {
            double tau = 1.0 / (2.0 * Math.PI * cutoff);
            return 1.0 / (1.0 + tau / dt);
        }

        public double Filter(double t, double x)
        {
            if (double.IsNaN(_x) || t <= _t)
            {
                _x = x;
                _t = t;
                return x;
            }

            double dt = t - _t;
            double dx = (x - _x) / dt;
            _dx += Alpha(_dCutoff, dt) * (dx - _dx);
            double cutoff = _minCutoff + _beta * Math.Abs(_dx);
            _x += Alpha(cutoff, dt) * (x - _x);
            _t = t;
            return _x;
        }

        public void Reset() => _x = double.NaN;
    }

    /// <summary>The maximum of the values over the last seconds (a monotonic deque).</summary>
    public sealed class WindowMax
    {
        private readonly double _window;
        private readonly LinkedList<(double T, float Value)> _items = new();

        public WindowMax(double window)
        {
            _window = window;
        }

        public float Add(double t, float value)
        {
            while (_items.Count > 0 && _items.Last!.Value.Value <= value)
            {
                _items.RemoveLast();
            }

            _items.AddLast((t, value));
            return Get(t);
        }

        public float Get(double t)
        {
            while (_items.Count > 0 && _items.First!.Value.T < t - _window)
            {
                _items.RemoveFirst();
            }

            return _items.Count > 0 ? _items.First!.Value.Value : float.NaN;
        }

        public void Clear() => _items.Clear();
    }

    /// <summary>
    /// Count the supermans of a player lying on the belly, and read the bank
    /// from the roll of the elbows (DESIGN.md, section 5).
    /// </summary>
    /// <remarks>
    /// <para>
    /// The <see cref="Lift"/> is how far the lower shoulder rose above its
    /// resting height (the lowest over the last seconds), in the unit of the
    /// player (the widest shoulders over the last seconds). A stroke counts when
    /// the lift rises above <see cref="SwimSettings.StrokeUp"/>, and the next
    /// one once it fell below <see cref="SwimSettings.StrokeDown"/>.
    /// </para>
    /// <para>
    /// The meter does not know the speed: the game turns each stroke into a
    /// kick of the dolphin (see scenes/level/swimmer.gd), because the boosters
    /// and the growths change it.
    /// </para>
    /// <para>The instance is not thread-safe; use it from a single thread only.</para>
    /// </remarks>
    public sealed class SwimMeter
    {
        public readonly SwimSettings Settings;

        private readonly WindowMax _unit;
        private WindowMax _rest;
        private float _restUnit = float.NaN;
        private readonly OneEuroFilter _liftFilter;
        private readonly OneEuroFilter _rollFilter;
        private double _upSince = double.NaN;
        private bool _banking;

        public SwimMeter(SwimSettings? settings = null)
        {
            Settings = settings ?? new SwimSettings();
            _unit = new WindowMax(Settings.UnitWindow);
            _rest = new WindowMax(Settings.RestWindow);
            _liftFilter = new OneEuroFilter(Settings.MinCutoff, Settings.Beta);
            _rollFilter = new OneEuroFilter(Settings.MinCutoff, Settings.Beta);
        }

        /// <summary>The unit of the player in frame pixels; NaN before.</summary>
        public float Unit { get; private set; } = float.NaN;

        /// <summary>The resting height of the lower shoulder, in frame pixels; NaN before.</summary>
        public float RestY { get; private set; } = float.NaN;

        /// <summary>The line to lift the lower shoulder above for a stroke, in frame pixels; NaN before.</summary>
        public float LineY => float.IsNaN(RestY) || float.IsNaN(Unit) ? float.NaN : RestY - Settings.StrokeUp * Unit;

        /// <summary>How far the lower shoulder rose above its rest, in units; NaN when not seen.</summary>
        public float Lift { get; private set; } = float.NaN;

        /// <summary>Whether the player is up in a superman now.</summary>
        public bool IsUp { get; private set; }

        /// <summary>How long the player has held the superman up, in seconds; 0 when down.</summary>
        public double Hold { get; private set; }

        /// <summary>How many strokes (supermans) were counted.</summary>
        public int Strokes { get; private set; }

        /// <summary>The roll, filtered; NaN when not seen.</summary>
        public float Roll { get; private set; } = float.NaN;

        /// <summary>
        /// The bank in [-1, 1], with a dead zone; positive when the left side is
        /// higher, which turns the dolphin to the right.
        /// </summary>
        public float Bank { get; private set; }

        public void Reset()
        {
            _unit.Clear();
            _rest = new WindowMax(Settings.RestWindow);
            _restUnit = float.NaN;
            _liftFilter.Reset();
            _rollFilter.Reset();
            _upSince = double.NaN;
            _banking = false;
            Unit = RestY = Lift = Roll = float.NaN;
            IsUp = false;
            Hold = 0;
            Bank = 0f;
        }

        /// <summary>Observe the signals of a frame at the time <paramref name="t"/> (seconds).</summary>
        public void Observe(double t, SwimSignals signals)
        {
            var s = Settings;
            Unit = signals.Width > 1f ? _unit.Add(t, signals.Width) : _unit.Get(t);
            Lift = float.NaN;
            if (!float.IsNaN(Unit) && !float.IsNaN(signals.Y))
            {
                // A new rest when the player came closer or went away, or stayed
                // "lifted" for longer than any superman: she lies at a new height.
                bool moved = float.IsNaN(_restUnit) || Math.Abs(Unit - _restUnit) > s.RebaselineUnitChange * _restUnit;
                bool stuck = IsUp && t - _upSince > s.RebaselineAfter;
                if (moved || stuck)
                {
                    _rest = new WindowMax(s.RestWindow);
                    _restUnit = Unit;
                    IsUp = false;
                    _upSince = double.NaN;
                }

                RestY = _rest.Add(t, signals.Y);
                Lift = (float)_liftFilter.Filter(t, (RestY - signals.Y) / Unit);
            }

            if (!float.IsNaN(Lift))
            {
                if (!IsUp && Lift >= s.StrokeUp)
                {
                    IsUp = true;
                    _upSince = t;
                    Strokes++;
                }
                else if (IsUp && Lift <= s.StrokeDown)
                {
                    IsUp = false;
                    _upSince = double.NaN;
                }
            }

            Hold = IsUp ? t - _upSince : 0.0;

            Roll = float.IsNaN(signals.Roll) ? float.NaN : (float)_rollFilter.Filter(t, signals.Roll);
            if (float.IsNaN(Roll))
            {
                _banking = false;
                Bank = 0f;
                return;
            }

            float magnitude = Math.Abs(Roll);
            _banking = magnitude >= (_banking ? s.BankExit : s.BankEnter);
            Bank = _banking
                ? MathF.CopySign(Math.Clamp((magnitude - s.BankExit) / (s.BankFull - s.BankExit), 0f, 1f), Roll)
                : 0f;
        }
    }
}  // namespace BeADolphin.Vision
