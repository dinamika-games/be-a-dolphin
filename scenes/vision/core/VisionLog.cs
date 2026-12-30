using System;
using System.Collections.Generic;
using System.Globalization;
using System.IO;
using System.Linq;

// NOTE (mristin):
// The files in core/ must not depend on Godot so that we can unit-test the
// vision outside of the engine. See tests/BeADolphin.Tests.

namespace BeADolphin.Vision
{
    /// <summary>
    /// Write one line for each detection of a game into a table (CSV): what the
    /// detector saw, how long it took and what the meters made of it, to find out
    /// afterwards why the controls did not follow the player.
    /// </summary>
    /// <remarks>
    /// Only numbers, never a picture, and the file stays on the computer. The
    /// last <see cref="Kept"/> games are kept. dev/vision/read_vision_log.py sums
    /// a file up. The instance is not thread-safe.
    /// </remarks>
    public sealed class VisionLog : IDisposable
    {
        public const int Kept = 5;
        private const string Prefix = "vision_";

        private readonly StreamWriter _writer;

        public VisionLog(string directory)
        {
            Directory.CreateDirectory(directory);
            var old = Directory.GetFiles(directory, Prefix + "*.csv").OrderByDescending(path => path).Skip(Kept - 1);
            foreach (string path in old)
            {
                File.Delete(path);
            }

            string name = Prefix + DateTime.Now.ToString("yyyy-MM-ddTHH.mm.ss", CultureInfo.InvariantCulture) + ".csv";
            _writer = new StreamWriter(System.IO.Path.Combine(directory, name));
            _writer.WriteLine(
                "t,player,age_ms,inference_ms,camera_frames,copy_ms,game_fps,"
                + "heads,head_score,hands,hand_scores,left_seen,right_seen,"
                + "head_box,hand_boxes,"
                + string.Join(",", VisionRecorder.SignalNames));
        }

        /// <summary>Write what one detection gave for one player.</summary>
        /// <param name="ageMs">How old the picture was when the game used it.</param>
        /// <param name="cameraFrames">How many pictures the camera gave since the last detection.</param>
        /// <param name="copyMs">How long the main thread took to copy the last picture.</param>
        public void Write(
            double t, int player, double ageMs, double inferenceMs, int cameraFrames, double copyMs, double gameFps,
            IReadOnlyList<Detection> heads, IReadOnlyList<Detection> hands, HandSignals seen, float[] signals
        )
        {
            static string N(double value, string format = "0.###") =>
                double.IsNaN(value) ? "" : value.ToString(format, CultureInfo.InvariantCulture);
            string scores = string.Join(" ", hands.Select(hand => N(hand.Score, "0.00")));
            double head = heads.Count > 0 ? heads.Max(one => one.Score) : double.NaN;
            // The middle and the size of a box, in pixels of the picture (not mirrored:
            // the player's left hand is at the right), to tell a hand missed from
            // one out of the picture.
            static string Box(BoundingBox box) =>
                string.Join(":", N(box.CenterX, "0"), N(box.CenterY, "0"), N(box.Width, "0"), N(box.Height, "0"));
            _writer.WriteLine(string.Join(",", new[]
            {
                N(t), N(player), N(ageMs, "0"), N(inferenceMs, "0.0"), N(cameraFrames), N(copyMs, "0.0"), N(gameFps, "0"),
                N(heads.Count), N(head, "0.00"), N(hands.Count), scores,
                seen.Left != null ? "1" : "0", seen.Right != null ? "1" : "0",
                seen.Head is { } mine ? Box(mine) : "", string.Join(" ", hands.Select(hand => Box(hand.Box))),
            }.Concat(signals.Select(value => N(value)))));
        }

        /// <summary>Write out what is not on the disk yet (a game that crashes keeps the rest).</summary>
        public void Flush() => _writer.Flush();

        public void Dispose() => _writer.Dispose();
    }
}  // namespace BeADolphin.Vision
