using System;
using System.Collections.Generic;

using BeADolphin.Vision;

// NOTE (mristin):
// The tests of the HandMeter and the HandAssignment on made-up boxes over time
// (the camera is never opened). A plain program, so that no test framework is
// needed: each test is a method; a failed check throws.

namespace BeADolphin.Tests
{
    /// <summary>A player lying in front of the camera, made up: her head and hands at 30 frames a second.</summary>
    internal sealed class Player
    {
        public const double Fps = 30.0;

        /// <summary>The head's height in pixels: the unit.</summary>
        public float Head = 100f;
        public float X = 320f;

        /// <summary>The head's rest: the hands (10 px below it) rest 0.3 heads below the swim line (343 px).</summary>
        public float Y = 363f;

        /// <summary>The height of the frame in pixels.</summary>
        public const int Height = 480;

        /// <summary>How high each hand is lifted above its rest, in heads; the head's lift.</summary>
        public float LeftLift;
        public float RightLift;
        public float HeadLift;

        public bool SeeHead = true;
        public bool SeeLeft = true;
        public bool SeeRight = true;

        public double T;

        /// <summary>The boxes of this frame; the left hand on the right of the (not mirrored) frame.</summary>
        public HandSignals Signals()
        {
            float hand = Head * 0.5f;
            var head = BoundingBox.FromCenter(X, Y - HeadLift * Head, Head * 0.9f, Head);
            var left = BoundingBox.FromCenter(X + 0.9f * Head, Y + 0.1f * Head - LeftLift * Head, hand, hand);
            var right = BoundingBox.FromCenter(X - 0.9f * Head, Y + 0.1f * Head - RightLift * Head, hand, hand);
            return new HandSignals(
                SeeHead ? head : null, SeeLeft ? left : null, SeeRight ? right : null);
        }

        /// <summary>The head and the hands as the detector would list them.</summary>
        public void Detections(List<Detection> heads, List<Detection> hands)
        {
            var signals = Signals();
            if (signals.Head is { } head)
            {
                heads.Add(new Detection(head, 0.9f));
            }

            if (signals.Left is { } left)
            {
                hands.Add(new Detection(left, 0.7f));
            }

            if (signals.Right is { } right)
            {
                hands.Add(new Detection(right, 0.6f));
            }
        }

        /// <summary>How many heads to lift the hands to a line at that part of the picture's height.</summary>
        public float LiftTo(float line) => (Y + 0.1f * Head - line * Height) / Head;

        /// <summary>The lower hand's center y now, in frame pixels.</summary>
        public float LowerHandY() => Y + 0.1f * Head - Math.Min(LeftLift, RightLift) * Head;
    }

    internal static class Program
    {
        private static int _checks;

        private static void Check(bool condition, string what)
        {
            _checks++;
            if (!condition)
            {
                throw new Exception(what);
            }
        }

        /// <summary>Run the meter on the player for the seconds, calling <paramref name="each"/> before every frame.</summary>
        private static void Run(HandMeter meter, Player player, double seconds, Action<Player>? each = null)
        {
            int frames = (int)Math.Round(seconds * Player.Fps);
            for (int i = 0; i < frames; i++)
            {
                each?.Invoke(player);
                meter.Observe(player.T, player.Signals(), Player.Height);
                player.T += 1.0 / Player.Fps;
            }
        }

        /// <summary>Lift both hands to <paramref name="lift"/> heads (in 0.3 s), hold, lower (in 0.3 s), rest.</summary>
        private static void Superman(HandMeter meter, Player player, float lift, double hold = 0.6, double rest = 2.0)
        {
            double start = player.T;
            Run(meter, player, 0.3 + hold + 0.3, p =>
            {
                double u = p.T - start;
                float k = (float)(u < 0.3 ? u / 0.3 : u < 0.3 + hold ? 1.0 : Math.Max(0.0, 1.0 - (u - 0.3 - hold) / 0.3));
                p.LeftLift = p.RightLift = lift * k;
                p.HeadLift = 0.5f * lift * k;
            });
            player.LeftLift = player.RightLift = player.HeadLift = 0f;
            Run(meter, player, rest);
        }

        private static (HandMeter, Player) Lying()
        {
            var meter = new HandMeter();
            var player = new Player();
            Run(meter, player, 3.0);
            return (meter, player);
        }

        private static void RestCountsNothing()
        {
            var (meter, player) = Lying();
            Run(meter, player, 5.0);
            Check(meter.Strokes == 0 && meter.Jumps == 0, "resting counts no stroke and no jump");
            Check(!meter.IsUp && meter.Bank == 0f, "resting is neither up nor banking");
            Check(Math.Abs(meter.Unit - 100f) < 0.01f, $"the unit is the head's height, got {meter.Unit}");
            Check(Math.Abs(meter.RestY - player.Y) < 0.5f, "the rest is where the head lies");
            Check(meter.ByHands, "with both hands seen, the hands lift");
        }

        private static void LinesAreTheThresholds()
        {
            var (meter, player) = Lying();
            float swimLine = meter.Settings.SwimLine * Player.Height;
            float jumpLine = meter.Settings.JumpLine * Player.Height;
            Check(jumpLine < swimLine, "the jump line is above the swim line");

            // The decision follows the drawn lines: when a stroke counts, the
            // lower hand is above the swim line; when a jump counts, above the
            // jump line (the filter only lags, it never runs ahead).
            // One slow lift to 2.25 heads and down again, frame by frame.
            double start = player.T;
            int strokes = 0;
            int jumps = 0;
            int frames = (int)(3.0 * Player.Fps);
            for (int i = 0; i < frames; i++)
            {
                double u = player.T - start;
                player.LeftLift = player.RightLift = (float)(1.5 * (u < 1.5 ? u : 3.0 - u));
                meter.Observe(player.T, player.Signals(), Player.Height);
                if (meter.Strokes > strokes)
                {
                    strokes = meter.Strokes;
                    Check(player.LowerHandY() <= swimLine, "a stroke counts only with both hands above the swim line");
                }

                if (meter.Jumps > jumps)
                {
                    jumps = meter.Jumps;
                    Check(player.LowerHandY() <= jumpLine, "a jump counts only with both hands above the jump line");
                }

                player.T += 1.0 / Player.Fps;
            }

            Check(strokes == 1 && jumps == 1, "the frame-by-frame lift: 1 stroke, 1 jump");
        }

        private static void SupermansCount()
        {
            var (meter, player) = Lying();
            for (int k = 0; k < 3; k++)
            {
                Superman(meter, player, 0.7f);
            }

            Check(meter.Strokes == 3, $"three supermans above the swim line: 3 strokes, got {meter.Strokes}");
            Check(meter.Jumps == 0, "below the jump line: no jump");
            Check(!meter.IsUp, "down again after the supermans");
        }

        private static void BelowTheSwimLineCountsNothing()
        {
            var (meter, player) = Lying();
            Superman(meter, player, 0.2f);
            Superman(meter, player, 0.2f);
            Check(meter.Strokes == 0, $"hands below the swim line: no stroke, got {meter.Strokes}");
        }

        private static void HoldingIsUp()
        {
            var (meter, player) = Lying();
            player.LeftLift = player.RightLift = 0.7f;
            Run(meter, player, 2.0);
            Check(meter.IsUp && meter.Hold > 1.5, $"holding the hands up holds, got {meter.IsUp}, {meter.Hold:F2}");
            Check(meter.Strokes == 1, "a hold is one stroke");
        }

        private static void JumpCounts()
        {
            var (meter, player) = Lying();
            bool high = false;
            double start = player.T;
            Run(meter, player, 1.5, p =>
            {
                double u = p.T - start;
                p.LeftLift = p.RightLift = u < 0.4 ? (float)(u / 0.4 * 2.0) : u < 1.0 ? 2.0f : 0f;
                high |= meter.IsHigh;
            });
            player.LeftLift = player.RightLift = 0f;
            Run(meter, player, 2.0);
            Check(high, "both hands above the jump line are high");
            Check(meter.Jumps == 1 && meter.Strokes == 1, $"a jump is also a stroke, got {meter.Jumps}, {meter.Strokes}");
            Check(!meter.IsHigh && !meter.IsUp, "down after the jump");
        }

        /// <summary>A slow sway of 0.12 heads and a jitter of 0.05: the hands of a child holding still.</summary>
        private static float Tremble(double t, Random random) =>
            0.12f * (float)Math.Sin(2.0 * Math.PI * 0.7 * t) + (float)(random.NextDouble() - 0.5) * 0.1f;

        private static void HysteresisAtTheLine()
        {
            var (meter, player) = Lying();
            var random = new Random(7);
            float line = player.LiftTo(meter.Settings.SwimLine);
            Run(meter, player, 3.0, p =>
            {
                // Up to the line, then trembling around it.
                p.LeftLift = p.RightLift = line + 0.05f + Tremble(p.T, random);
            });
            Check(meter.Strokes == 1, $"trembling at the swim line is one stroke, got {meter.Strokes}");
            float jump = player.LiftTo(meter.Settings.JumpLine);
            Run(meter, player, 3.0, p =>
            {
                p.LeftLift = p.RightLift = jump + 0.05f + Tremble(p.T, random);
            });
            Check(meter.Jumps == 1, $"trembling at the jump line is one jump, got {meter.Jumps}");
        }

        private static void BankLeftAndRight()
        {
            var (meter, player) = Lying();
            player.LeftLift = 0.6f;
            Run(meter, player, 1.0);
            Check(meter.Bank > 0.3f, $"the left hand up banks to the right (+), got {meter.Bank:F2}");
            Check(meter.Strokes == 0, "a bank is no stroke");
            player.LeftLift = 0f;
            Run(meter, player, 1.0);
            Check(meter.Bank == 0f, "level hands do not bank");
            player.RightLift = 0.6f;
            Run(meter, player, 1.0);
            Check(meter.Bank < -0.3f, $"the right hand up banks to the left (-), got {meter.Bank:F2}");
            Check(meter.Strokes == 0, "a bank to the other side is no stroke either");
            player.RightLift = 0.05f;
            Run(meter, player, 1.0);
            Check(meter.Bank == 0f, "a small tilt is in the dead zone");
        }

        private static void MissingHandFrames()
        {
            var (meter, player) = Lying();
            double start = player.T;
            bool everDown = false;
            Run(meter, player, 1.5, p =>
            {
                double u = p.T - start;
                p.LeftLift = p.RightLift = u < 0.3 ? (float)(u / 0.3 * 0.7) : 0.7f;

                // The detector misses the left hand for 0.2 s in the middle, and
                // the right one in every third frame.
                p.SeeLeft = !(u > 0.6 && u < 0.8);
                p.SeeRight = (int)(u * Player.Fps) % 3 != 0;
                if (u > 0.5)
                {
                    everDown |= !meter.IsUp;
                }
            });
            Check(meter.Strokes == 1, $"a superman with missed hands is one stroke, got {meter.Strokes}");
            Check(!everDown, "missing hands for a moment keep the superman up");
            player.SeeLeft = player.SeeRight = true;
            player.LeftLift = player.RightLift = 0f;
            Run(meter, player, 2.0);

            // Both hands gone for a second: the head is seen at rest.
            player.SeeLeft = player.SeeRight = false;
            Run(meter, player, 1.0);
            Check(!meter.ByHands && meter.Bank == 0f && float.IsNaN(meter.Roll), "without the hands, the head lifts and nothing banks");
            Check(meter.Strokes == 1 && !meter.IsUp, "losing the hands is no stroke");
        }

        private static void HandsLostDuringSuperman()
        {
            var (meter, player) = Lying();

            // Arms up (the head stays down), the hands lost for 0.8 s, back up.
            double start = player.T;
            Run(meter, player, 2.0, p =>
            {
                double u = p.T - start;
                p.LeftLift = p.RightLift = u < 0.3 ? (float)(u / 0.3 * 0.7) : 0.7f;
                p.SeeLeft = p.SeeRight = !(u > 0.6 && u < 1.4);
            });
            Check(meter.Strokes == 1 && meter.IsUp, $"hands lost for a while in a superman: one stroke, still up; got {meter.Strokes}, {meter.IsUp}");

            // Lost for good while up, the head at rest: down after a second.
            player.SeeLeft = player.SeeRight = false;
            Run(meter, player, 1.5);
            Check(!meter.IsUp && meter.Strokes == 1, "hands lost for good: down, no new stroke");
        }

        private static void HeadAlone()
        {
            var meter = new HandMeter();
            var player = new Player { SeeLeft = false, SeeRight = false };
            Run(meter, player, 3.0);
            Check(!float.IsNaN(meter.RestY), "the head gives the rest without the hands");
            for (int k = 0; k < 2; k++)
            {
                double start = player.T;
                Run(meter, player, 1.0, p =>
                {
                    double u = p.T - start;
                    p.HeadLift = u < 0.3 ? (float)(u / 0.3 * 0.6) : u < 0.7 ? 0.6f : 0f;
                });
                player.HeadLift = 0f;
                Run(meter, player, 2.0);
            }

            Check(meter.Strokes == 2, $"the head alone lifts: 2 strokes, got {meter.Strokes}");
        }

        private static void HeadOutlierIsSkipped()
        {
            var (meter, player) = Lying();
            Run(meter, player, 0.5, p =>
            {
                // One frame of a head box three times as big (seen in the movement test).
                p.Head = Math.Abs(p.T - 3.2) < 0.02 ? 300f : 100f;
            });
            player.Head = 100f;
            Run(meter, player, 1.0);
            Check(Math.Abs(meter.Unit - 100f) < 0.01f, $"one huge head does not change the unit, got {meter.Unit}");
            Check(meter.Strokes == 0, "one huge head is no stroke");
        }

        private static void LinesStandStill()
        {
            var (meter, player) = Lying();

            // She crawls closer: the head grows to 1.5 times, lower in the picture.
            double start = player.T;
            Run(meter, player, 1.0, p =>
            {
                float u = (float)Math.Min(1.0, (p.T - start) / 1.0);
                p.Head = 100f + 50f * u;
                p.Y = 363f + 60f * u;
            });
            player.Head = 150f;
            player.Y = 423f;
            Run(meter, player, 8.0);
            Check(Math.Abs(meter.Unit - 150f) < 0.01f, $"the unit follows the closer head, got {meter.Unit}");
            Check(!meter.IsUp && meter.Strokes == 0, "moving and lying lower is no stroke");

            // The hands rest at 438 px now, 95 px below the line: 0.5 heads do
            // not reach it any more, 0.8 heads do.
            Superman(meter, player, 0.5f);
            Check(meter.Strokes == 0, "the swim line did not come along");
            Superman(meter, player, 0.8f);
            Check(meter.Strokes == 1, "above the line it is a stroke");
        }

        private static void HandsRestingAboveTheLine()
        {
            // The screen is tilted too low: her resting hands are above the
            // swim line. That is one stroke, held, however long; and once she
            // tilts the screen right, the next superman counts.
            var meter = new HandMeter();
            var player = new Player { Y = 309f };
            Run(meter, player, 12.0);
            Check(meter.IsUp && meter.Strokes == 1, $"resting above the line stays up, got {meter.IsUp}, {meter.Strokes}");
            player.Y = 379f;
            Run(meter, player, 1.0);
            Check(!meter.IsUp && meter.Strokes == 1, "the screen tilted: down");
            Superman(meter, player, 0.8f);
            Check(meter.Strokes == 2, "and the next superman counts");
        }

        private static void AssignOnePlayer()
        {
            var player = new Player();
            var heads = new List<Detection>();
            var hands = new List<Detection>();
            player.Detections(heads, hands);

            // A hand far away (another person's): not hers.
            hands.Add(new Detection(BoundingBox.FromCenter(620f, 40f, 40f, 40f), 0.9f));
            var signals = HandAssignment.Assign(heads, hands, 640, 0, 1);
            Check(signals.Head != null && signals.Left != null && signals.Right != null, "head and both hands assigned");
            Check(signals.Left!.Value.CenterX > signals.Right!.Value.CenterX, "her left hand is on the right of the frame");
            Check(Math.Abs(signals.Left!.Value.CenterX - 410f) < 0.5f, "the far hand is not hers");

            // A second, smaller head at the edge: the child in the middle stays the player.
            heads.Add(new Detection(BoundingBox.FromCenter(600f, 200f, 70f, 80f), 0.95f));
            signals = HandAssignment.Assign(heads, hands, 640, 0, 1);
            Check(Math.Abs(signals.Head!.Value.CenterX - 320f) < 0.5f, "the bigger, middle head is the player's");

            // Without a head, one hand alone tells nothing; two hands are both.
            signals = HandAssignment.Assign(new List<Detection>(), hands.GetRange(0, 1), 640, 0, 1);
            Check(signals.IsEmpty, "one hand without a head is nobody's");
            signals = HandAssignment.Assign(new List<Detection>(), hands.GetRange(0, 2), 640, 0, 1);
            Check(signals.Left != null && signals.Right != null && signals.Head == null, "two hands without a head");
        }

        private static void TwoPlayers()
        {
            // Player 0 plays the left of the mirrored picture: the right of the frame.
            var a = new Player { X = 480f, Head = 80f };
            var b = new Player { X = 160f, Head = 90f };
            var meters = new[] { new HandMeter(), new HandMeter() };
            double t = 0.0;
            void Frames(double seconds, Action<double>? each = null)
            {
                int frames = (int)Math.Round(seconds * Player.Fps);
                for (int i = 0; i < frames; i++)
                {
                    each?.Invoke(t);
                    var heads = new List<Detection>();
                    var hands = new List<Detection>();
                    a.Detections(heads, hands);
                    b.Detections(heads, hands);
                    for (int k = 0; k < 2; k++)
                    {
                        meters[k].Observe(t, HandAssignment.Assign(heads, hands, 640, k, 2), Player.Height);
                    }

                    t += 1.0 / Player.Fps;
                }
            }

            Frames(3.0);
            Check(Math.Abs(meters[0].Unit - 80f) < 0.01f && Math.Abs(meters[1].Unit - 90f) < 0.01f, "each player has her own head");
            double start = t;
            Frames(1.2, now =>
            {
                double u = now - start;
                a.LeftLift = a.RightLift = u < 0.3 ? (float)(u / 0.3 * 0.7) : u < 0.9 ? 0.7f : 0f;
                b.RightLift = 0.6f;
            });
            a.LeftLift = a.RightLift = 0f;
            Check(meters[1].Bank < -0.3f, $"player 1 banks to the left, got {meters[1].Bank:F2}");
            Check(meters[0].Bank == 0f, "player 0 does not bank");
            b.RightLift = 0f;
            Frames(2.0);
            Check(meters[0].Strokes == 1 && meters[1].Strokes == 0, $"only player 0 stroked, got {meters[0].Strokes}, {meters[1].Strokes}");

            // Player 1 leaves: player 0 swims on, player 1 is seen no more.
            b.SeeHead = b.SeeLeft = b.SeeRight = false;
            Frames(1.0);
            Check(meters[1].Head == null && meters[1].Left == null, "the boxes of a player who left fade");
            Check(meters[0].Head != null, "the other player stays");
        }

        private static int Main()
        {
            var tests = new (string Name, Action Test)[]
            {
                (nameof(RestCountsNothing), RestCountsNothing),
                (nameof(LinesAreTheThresholds), LinesAreTheThresholds),
                (nameof(SupermansCount), SupermansCount),
                (nameof(BelowTheSwimLineCountsNothing), BelowTheSwimLineCountsNothing),
                (nameof(HoldingIsUp), HoldingIsUp),
                (nameof(JumpCounts), JumpCounts),
                (nameof(HysteresisAtTheLine), HysteresisAtTheLine),
                (nameof(BankLeftAndRight), BankLeftAndRight),
                (nameof(MissingHandFrames), MissingHandFrames),
                (nameof(HandsLostDuringSuperman), HandsLostDuringSuperman),
                (nameof(HeadAlone), HeadAlone),
                (nameof(HeadOutlierIsSkipped), HeadOutlierIsSkipped),
                (nameof(LinesStandStill), LinesStandStill),
                (nameof(HandsRestingAboveTheLine), HandsRestingAboveTheLine),
                (nameof(AssignOnePlayer), AssignOnePlayer),
                (nameof(TwoPlayers), TwoPlayers),
            };
            int failed = 0;
            foreach (var (name, test) in tests)
            {
                try
                {
                    test();
                    Console.WriteLine($"ok   {name}");
                }
                catch (Exception exception)
                {
                    failed++;
                    Console.WriteLine($"FAIL {name}: {exception.Message}");
                }
            }

            Console.WriteLine($"{tests.Length - failed} of {tests.Length} tests passed ({_checks} checks).");
            return failed == 0 ? 0 : 1;
        }
    }
}  // namespace BeADolphin.Tests
