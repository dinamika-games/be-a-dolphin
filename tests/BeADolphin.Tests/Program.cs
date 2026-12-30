using System;
using System.Collections.Generic;

using BeADolphin.Vision;

// NOTE (mristin):
// The tests of the HandMeter and the HandAssignment on made-up boxes over time
// (the camera is never opened). A plain program, so that no test framework is
// needed: each test is a method; a failed check throws.

namespace BeADolphin.Tests
{
    /// <summary>A player lying in front of the camera, made up: her head and hands at 15 pictures a second.</summary>
    internal sealed class Player
    {
        public const double Fps = 15.0;

        /// <summary>The height of the frame in pixels.</summary>
        public const int Height = 480;

        /// <summary>The head's height in pixels: the unit.</summary>
        public float Head = 100f;
        public float X = 320f;

        /// <summary>The middle of the resting head: 0.4 heads below the swim band (210 to 260 px).</summary>
        public float Y = 300f;

        /// <summary>How high the head is lifted above its rest, in heads.</summary>
        public float Lift;

        /// <summary>How far each hand is below the middle of the head, in heads (resting on the floor: 0.8).</summary>
        public float LeftDrop = 0.8f;
        public float RightDrop = 0.8f;

        public bool SeeHead = true;
        public bool SeeLeft = true;
        public bool SeeRight = true;

        public double T;

        public float HeadY => Y - Lift * Head;

        /// <summary>The boxes of this frame; the left hand on the right of the (not mirrored) frame.</summary>
        public HandSignals Signals()
        {
            float hand = Head * 0.4f;
            var head = BoundingBox.FromCenter(X, HeadY, Head * 0.9f, Head);
            var left = BoundingBox.FromCenter(X + 1.2f * Head, HeadY + LeftDrop * Head, hand, hand);
            var right = BoundingBox.FromCenter(X - 1.2f * Head, HeadY + RightDrop * Head, hand, hand);
            return new HandSignals(SeeHead ? head : null, SeeLeft ? left : null, SeeRight ? right : null);
        }

        /// <summary>The head and the hands as the detector would list them.</summary>
        public void Detections(List<Detection> heads, List<Detection> hands, float handScore = 0.7f)
        {
            var signals = Signals();
            if (signals.Head is { } head)
            {
                heads.Add(new Detection(head, 0.9f));
            }

            if (signals.Left is { } left)
            {
                hands.Add(new Detection(left, handScore));
            }

            if (signals.Right is { } right)
            {
                hands.Add(new Detection(right, handScore));
            }
        }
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

        /// <summary>Go up and down with the head, <paramref name="lift"/> heads high, once in <paramref name="period"/>.</summary>
        private static void Bob(HandMeter meter, Player player, float lift, double period, double seconds)
        {
            double start = player.T;
            Run(meter, player, seconds, p =>
                p.Lift = lift * 0.5f * (1f - (float)Math.Cos((p.T - start) / period * 2.0 * Math.PI)));
        }

        private static (HandMeter, Player) Lying()
        {
            var meter = new HandMeter();
            var player = new Player();
            Run(meter, player, 3.0);
            return (meter, player);
        }

        private static void RestIsRest()
        {
            var (meter, player) = Lying();
            var random = new Random(7);
            float rest = player.Y;
            Run(meter, player, 6.0, p => p.Y = rest + (float)(random.NextDouble() - 0.5) * 4f);
            Check(meter.Strokes == 0 && meter.Jumps == 0, "resting counts no stroke and no jump");
            Check(meter.Effort < 0.05f, $"a trembling box is no effort, got {meter.Effort:F2}");
            Check(meter.Bank == 0f, "hands on the floor do not steer");
            Check(Math.Abs(meter.Unit - 100f) < 0.01f, $"the unit is the head's height, got {meter.Unit}");
        }

        private static void FasterIsMoreEffort()
        {
            var (meter, player) = Lying();
            Bob(meter, player, 1.0f, 6.0, 12.0);
            float slow = meter.Effort;
            Bob(meter, player, 1.0f, 2.5, 7.5);
            float fast = meter.Effort;
            Check(slow > 0.05f && slow < 0.6f, $"slow supermans are some effort, got {slow:F2}");
            Check(fast > slow + 0.2f, $"faster ones are more, got {slow:F2}, then {fast:F2}");
            player.Lift = 0f;
            Run(meter, player, 4.0);
            Check(meter.Effort == 0f, $"and lying still is none, got {meter.Effort:F2}");
        }

        private static void EffortIsSteady()
        {
            // No gaps at the turns, also if the head goes up quicker than down.
            foreach (double share in new[] { 0.5, 0.3 })
            {
                var (meter, player) = Lying();
                float least = 1f;
                float most = 0f;
                double start = player.T;
                Run(meter, player, 15.0, p =>
                {
                    double u = (p.T - start) / 3.5 % 1.0;
                    double phase = u < share ? u / share * 0.5 : 0.5 + (u - share) / (1.0 - share) * 0.5;
                    p.Lift = 0.5f * (1f - (float)Math.Cos(phase * 2.0 * Math.PI));
                    if (p.T - start > 6.0)
                    {
                        least = Math.Min(least, meter.Effort);
                        most = Math.Max(most, meter.Effort);
                    }
                });
                Check(least > 0.3f && most - least < 0.25f, $"a steady effort, got {least:F2} to {most:F2}");
            }
        }

        private static void ShortMovementsDoNotSwim()
        {
            // As on the logs of 2026-12-30: a head of 300 pixels going 0.08 of the picture
            // up and down, three times in two seconds, wherever it is.
            foreach (float y in new[] { 330f, 300f, 270f, 240f, 200f })
            {
                var meter = new HandMeter();
                var player = new Player { Head = 300f, Y = y };
                Run(meter, player, 3.0);
                int before = meter.Strokes;
                Bob(meter, player, 0.08f * Player.Height / 300f, 0.66, 8.0);
                Check(meter.Effort == 0f && meter.Strokes - before <= 1,
                    $"short and jerky at {y}: no effort, got {meter.Effort:F2}, {meter.Strokes - before} strokes");
            }

            // The same player, going all the way through the band.
            var close = new HandMeter();
            var her = new Player { Head = 300f, Y = 310f };
            Run(close, her, 3.0);
            Bob(close, her, 0.27f * Player.Height / 300f, 3.0, 9.0);
            Check(close.Strokes == 3 && close.Effort > 0.6f, $"long ones do, got {close.Effort:F2}, {close.Strokes} strokes");
        }

        private static void NearOrFarIsTheSame()
        {
            var efforts = new List<float>();
            foreach (float head in new[] { 90f, 140f })
            {
                var meter = new HandMeter();
                var player = new Player { Head = head };
                Run(meter, player, 3.0);
                Bob(meter, player, 1.2f, 2.5, 7.5);
                efforts.Add(meter.Effort);
            }

            Check(Math.Abs(efforts[0] - efforts[1]) < 0.1f, $"near or far alike, got {efforts[0]:F2}, {efforts[1]:F2}");
        }

        private static void HeadOverTheLines()
        {
            var (meter, player) = Lying();
            Bob(meter, player, 0.7f, 2.0, 4.0);
            Check(meter.Strokes == 0, $"turning back within the swim band: no stroke, got {meter.Strokes}");
            Bob(meter, player, 1.0f, 2.0, 6.0);
            Check(meter.Strokes == 3 && meter.Jumps == 0, $"3 strokes, no jump, got {meter.Strokes}, {meter.Jumps}");
            Bob(meter, player, 1.9f, 2.0, 2.0);
            Check(meter.Jumps == 1 && meter.Strokes == 4, $"a jump is a stroke, too, got {meter.Jumps}, {meter.Strokes}");
        }

        private static void HysteresisAtTheLine()
        {
            var (meter, player) = Lying();
            var random = new Random(7);
            Run(meter, player, 4.0, p => p.Lift = 0.9f + (float)(random.NextDouble() - 0.5) * 0.08f);
            Check(meter.Strokes == 1, $"trembling at the edge of the swim band is one stroke, got {meter.Strokes}");
        }

        private static void OneHandSteersToTheOtherSide()
        {
            var (meter, player) = Lying();
            player.LeftDrop = 0f;
            Run(meter, player, 1.0);
            Check(meter.Bank > 0.5f, $"the left hand up turns right (+), got {meter.Bank:F2}");
            player.LeftDrop = 0.8f;
            Run(meter, player, 1.0);
            Check(meter.Bank == 0f, "down again: straight on");
            player.RightDrop = 0f;
            Run(meter, player, 1.0);
            Check(meter.Bank < -0.5f, $"the right hand up turns left (-), got {meter.Bank:F2}");
            float level = meter.Bank;
            player.RightDrop = -0.5f;
            Run(meter, player, 1.0);
            Check(meter.Bank < level && meter.Bank >= -1f, "higher steers harder");
        }

        private static void TheRestingHandMayBeHidden()
        {
            var (meter, player) = Lying();
            player.SeeRight = false;
            player.LeftDrop = 0f;
            Run(meter, player, 2.0);
            Check(meter.Bank > 0.5f, $"one hand seen is enough to steer, got {meter.Bank:F2}");
            player.SeeLeft = false;
            Run(meter, player, 0.3);
            Check(meter.Bank > 0.5f, "a hand missed for a moment goes on steering");
            Run(meter, player, 1.0);
            Check(meter.Bank == 0f, "gone for good, it rests");
        }

        private static void BothHandsSteerByTheTilt()
        {
            var (meter, player) = Lying();
            player.LeftDrop = player.RightDrop = 0f;
            Run(meter, player, 1.0);
            Check(meter.Bank == 0f, "both hands level: straight on");
            player.LeftDrop = -0.9f;
            Run(meter, player, 1.0);
            Check(meter.Bank > 0.2f, $"the left one higher: right, got {meter.Bank:F2}");
            player.LeftDrop = 0f;
            player.RightDrop = -0.9f;
            Run(meter, player, 1.0);
            Check(meter.Bank < -0.2f, $"the right one higher: left, got {meter.Bank:F2}");
        }

        private static void SwimmingDoesNotSteer()
        {
            // The hands stay on the floor while the head goes up and down.
            var (meter, player) = Lying();
            double start = player.T;
            float most = 0f;
            Run(meter, player, 6.0, p =>
            {
                p.Lift = 0.4f * (1f - (float)Math.Cos((p.T - start) / 2.5 * 2.0 * Math.PI));
                p.LeftDrop = p.RightDrop = 0.8f + p.Lift;
                most = Math.Max(most, Math.Abs(meter.Bank));
            });
            Check(most == 0f, $"swimming goes straight on, got {most:F2}");
        }

        private static void TheTailFollowsTheHead()
        {
            var (meter, player) = Lying();
            Check(Math.Abs(meter.HeadLift) < 0.05f, "lying still: the tail in the middle");
            double start = player.T;
            float right = 0f;
            float all = 0f;
            Run(meter, player, 10.0, p =>
            {
                float wave = -(float)Math.Cos((p.T - start) / 2.5 * 2.0 * Math.PI);
                p.Lift = 0.3f * (1f + wave);
                if (p.T - start > 5.0 && Math.Abs(wave) > 0.6f)
                {
                    all++;
                    right += meter.HeadLift * wave > 0f ? 1f : 0f;
                }
            });
            Check(right / all > 0.95f, $"up with the head and down with it, got {right / all:P0}");
        }

        private static void HeadOutlierIsSkipped()
        {
            var (meter, player) = Lying();
            double at = player.T + 0.2;
            Run(meter, player, 0.6, p => p.Head = Math.Abs(p.T - at) < 0.04 ? 300f : 100f);
            player.Head = 100f;
            Run(meter, player, 1.0);
            Check(Math.Abs(meter.Unit - 100f) < 0.01f && meter.Strokes == 0, "one huge head changes nothing");
        }

        private static void HeadLost()
        {
            var (meter, player) = Lying();
            Bob(meter, player, 0.7f, 2.5, 5.0);
            player.SeeHead = false;
            Run(meter, player, 4.0);
            Check(!meter.IsUp && meter.Effort == 0f && meter.Bank == 0f, "nobody there: nothing swims");
        }

        private static void WeakHandsCarryOn()
        {
            var player = new Player();
            var heads = new List<Detection>();
            var weak = new List<Detection>();
            player.Detections(heads, weak, 0.2f);
            var signals = HandAssignment.Assign(heads, weak, 640, 0, 1);
            Check(signals.Left == null && signals.Right == null, "a weak hand out of nowhere is none");
            var before = player.Signals();
            signals = HandAssignment.Assign(heads, weak, 640, 0, 1, before.Left, before.Right);
            Check(signals.Left != null && signals.Right != null, "a weak hand where one just was goes on");

            // The face taken for a hand.
            var face = new List<Detection> { new(heads[0].Box, 0.9f) };
            signals = HandAssignment.Assign(heads, face, 640, 0, 1);
            Check(signals.Left == null && signals.Right == null, "the face is no hand");
        }

        private static void HandsAreFollowed()
        {
            var tracker = new HandTracker();
            Detection Hand(float x, float size, float score) =>
                new(BoundingBox.FromCenter(x, 220f, size, 0.8f * size), score);

            // A hand held up counts from the second picture on, also if it stays quite still.
            int counted = 0;
            for (int k = 0; k < 200; k++)
            {
                var up = tracker.Observe(1.0 + 0.1 * k, new[] { Hand(510f, 160f, 0.6f) }, 240f);
                counted += up[0].Score >= HandAssignment.NewHandScore ? 1 : 0;
            }

            Check(counted == 199, $"a hand held still for 20 seconds stays one, counted {counted} of 200");

            // A hand far behind her, small beside her head, is not hers, however clear;
            // nor is something larger than any hand.
            foreach (float size in new[] { 42f, 80f, 330f })
            {
                Check(tracker.Observe(30.0, new[] { Hand(545f, size, 0.9f) }, 240f).Count == 0,
                    $"no hand of hers is {size} pixels long");
                Check(tracker.PassedOver.Count == 1, "it is passed over");
            }

            // Of two players, the one with the smaller head may have the smaller hands.
            Check(tracker.Observe(31.0, new[] { Hand(545f, 80f, 0.9f) }, 240f, 160f, 240f).Count == 1,
                "a hand of the smaller player");

            // A weak hand counts the third time, near the first two.
            tracker.Reset();
            var weak = new[] { Hand(500f, 110f, 0.2f) };
            Check(tracker.Observe(1.0, weak, 240f)[0].Score < HandAssignment.NewHandScore, "a weak hand once is weak");
            Check(tracker.Observe(1.1, weak, 240f)[0].Score < HandAssignment.NewHandScore, "a weak hand twice is not yet one");
            Check(tracker.Observe(1.2, weak, 240f)[0].Score >= HandAssignment.NewHandScore, "the third time it is");
            Check(tracker.Observe(3.0, weak, 240f)[0].Score < HandAssignment.NewHandScore, "long after, it starts again");
        }

        private static void YuyvToRgb()
        {
            // Two pixels a row, and two bytes to spare at its end: grey, then a red and a dark one.
            byte[] yuyv = { 100, 128, 200, 128, 9, 9, 120, 100, 10, 200, 9, 9 };
            var rgb = new byte[12];
            LinuxCamera.ToRgb(yuyv, 6, 2, 2, rgb);
            byte[] wanted = { 100, 100, 100, 200, 200, 200, 228, 77, 63, 118, 0, 0 };
            Check(System.Linq.Enumerable.SequenceEqual(rgb, wanted), $"got {string.Join(" ", rgb)}");
        }

        private static void NoCameraIsNoError()
        {
            var camera = LinuxCamera.Start(new[] { "/dev/null", "/dev/no-such-camera" }, out string problem);
            Check(camera == null && problem.Length > 0, "no camera there, and it says why");
        }

        private static void AssignOnePlayer()
        {
            var player = new Player();
            var heads = new List<Detection>();
            var hands = new List<Detection>();
            player.Detections(heads, hands);

            // A hand far away (another person's): not hers.
            hands.Add(new Detection(BoundingBox.FromCenter(630f, 20f, 30f, 30f), 0.9f));
            var signals = HandAssignment.Assign(heads, hands, 640, 0, 1);
            Check(signals.Head != null && signals.Left != null && signals.Right != null, "head and both hands assigned");
            Check(signals.Left!.Value.CenterX > signals.Right!.Value.CenterX, "her left hand is on the right of the frame");
            Check(Math.Abs(signals.Left!.Value.CenterX - 440f) < 0.5f, "the far hand is not hers");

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
            var a = new Player { X = 480f, Head = 60f };
            var b = new Player { X = 160f, Head = 66f };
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
            Check(Math.Abs(meters[0].Unit - 60f) < 0.01f && Math.Abs(meters[1].Unit - 66f) < 0.01f, "each player has her own head");
            double start = t;
            b.RightDrop = 0f;
            Frames(5.0, now => a.Lift = 0.8f * (1f - (float)Math.Cos((now - start) / 2.5 * 2.0 * Math.PI)));
            a.Lift = 0f;
            Check(meters[1].Bank < -0.5f && meters[0].Bank == 0f, $"only player 1 steers, got {meters[1].Bank:F2}, {meters[0].Bank:F2}");
            Check(meters[0].Effort > 0.4f && meters[1].Effort < 0.05f, $"only player 0 swims, got {meters[0].Effort:F2}, {meters[1].Effort:F2}");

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
                (nameof(RestIsRest), RestIsRest),
                (nameof(FasterIsMoreEffort), FasterIsMoreEffort),
                (nameof(EffortIsSteady), EffortIsSteady),
                (nameof(ShortMovementsDoNotSwim), ShortMovementsDoNotSwim),
                (nameof(NearOrFarIsTheSame), NearOrFarIsTheSame),
                (nameof(HeadOverTheLines), HeadOverTheLines),
                (nameof(HysteresisAtTheLine), HysteresisAtTheLine),
                (nameof(OneHandSteersToTheOtherSide), OneHandSteersToTheOtherSide),
                (nameof(TheRestingHandMayBeHidden), TheRestingHandMayBeHidden),
                (nameof(BothHandsSteerByTheTilt), BothHandsSteerByTheTilt),
                (nameof(SwimmingDoesNotSteer), SwimmingDoesNotSteer),
                (nameof(TheTailFollowsTheHead), TheTailFollowsTheHead),
                (nameof(HeadOutlierIsSkipped), HeadOutlierIsSkipped),
                (nameof(HeadLost), HeadLost),
                (nameof(WeakHandsCarryOn), WeakHandsCarryOn),
                (nameof(HandsAreFollowed), HandsAreFollowed),
                (nameof(YuyvToRgb), YuyvToRgb),
                (nameof(NoCameraIsNoError), NoCameraIsNoError),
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
