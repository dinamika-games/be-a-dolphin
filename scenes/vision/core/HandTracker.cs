using System;
using System.Collections.Generic;

namespace BeADolphin.Vision
{
    /// <summary>
    /// Follow the hands from picture to picture, before they are given to the
    /// players (<see cref="HandAssignment"/>): a hand is about as large as such a
    /// hand can be beside the player's head, and counts once it was found a few
    /// times at about the same place.
    /// </summary>
    /// <remarks>
    /// <para>
    /// People and things behind the player, taken for a raised hand with scores up
    /// to 0.8, steered the dolphin whatever the player did (2026-12-30). They are
    /// farther away, so they are small in the picture.
    /// </para>
    /// <para>
    /// Only a raised hand steers, and a hand not found rests: so what matters most is
    /// that nothing else is taken for a raised hand.
    /// </para>
    /// <para>The instance is not thread-safe.</para>
    /// </remarks>
    public sealed class HandTracker
    {
        /// <summary>
        /// The longer side of a hand is between so many head heights: a smaller one is
        /// far behind the player (or no hand at all)...
        /// </summary>
        public const float Smallest = 0.38f;

        /// <summary>...and a larger one is something else.</summary>
        public const float Largest = 1.2f;

        /// <summary>
        /// A hand counts once it was found so many times, this picture included (as
        /// in Bird Dog): a thing mistaken for a hand mostly comes and goes...
        /// </summary>
        public const int Hits = 3;

        /// <summary>...or once less from this score on...</summary>
        public const float SureScore = 0.5f;

        /// <summary>...each time with at least this score...</summary>
        public const float WeakScore = 0.15f;

        /// <summary>...at most so many seconds ago...</summary>
        public const double SoonAfter = 0.6;

        /// <summary>...and this near (in head heights).</summary>
        public const float Near = 0.5f;

        private readonly record struct Find(double T, float X, float Y);

        private readonly List<Find> _finds = new();

        /// <summary>The finds of the last picture too small or too large for a hand of a player.</summary>
        public readonly List<Detection> PassedOver = new();

        public void Reset()
        {
            _finds.Clear();
            PassedOver.Clear();
        }

        /// <summary>
        /// Return the hands among the <paramref name="hands"/> found at the time
        /// <paramref name="t"/> (seconds); <paramref name="unit"/> is the height of a
        /// head in pixels. With two players, also give the heights of the smaller and
        /// of the larger head.
        /// </summary>
        public List<Detection> Observe(
            double t, IReadOnlyList<Detection> hands, float unit, float? smallerHead = null, float? largerHead = null
        )
        {
            float smallest = Smallest * (smallerHead ?? unit);
            float largest = Largest * (largerHead ?? unit);
            _finds.RemoveAll(find => t - find.T > SoonAfter || find.T > t);
            PassedOver.Clear();
            var result = new List<Detection>(hands.Count);
            int before = _finds.Count;
            foreach (var hand in hands)
            {
                float size = MathF.Max(hand.Box.Width, hand.Box.Height);
                if (size < smallest || size > largest)
                {
                    PassedOver.Add(hand);
                    continue;
                }

                int hits = 0;
                if (hand.Score >= WeakScore)
                {
                    hits = 1;
                    _finds.Add(new Find(t, hand.Box.CenterX, hand.Box.CenterY));
                }

                for (int i = 0; i < before; i++)
                {
                    float away = MathF.Max(
                        MathF.Abs(_finds[i].X - hand.Box.CenterX), MathF.Abs(_finds[i].Y - hand.Box.CenterY));
                    hits += away <= Near * unit ? 1 : 0;
                }

                // Not yet a hand, it only goes on where a hand was just seen.
                float score = hits >= (hand.Score >= SureScore ? Hits - 1 : Hits)
                    ? MathF.Max(hand.Score, HandAssignment.NewHandScore)
                    : MathF.Min(hand.Score, HandAssignment.NewHandScore - 0.01f);
                result.Add(new Detection(hand.Box, score));
            }

            return result;
        }
    }
}  // namespace BeADolphin.Vision
