using Godot;
using System;
using System.Collections.Concurrent;
using System.Collections.Generic;
using System.Diagnostics;
using System.Globalization;
using System.Threading;

using BeADolphin.Vision;

/// <summary>
/// Capture the webcam, find the players' heads and hands on a background
/// thread, and count their strokes and jumps and read their banks (see
/// <see cref="HandMeter"/>).
/// </summary>
/// <remarks>
/// <para>
/// The detector thread runs YOLOX-Body-Head-Hand back to back (see
/// <see cref="YoloxHeadDetector"/>). The main thread only copies a camera frame
/// when the thread asks for one, so that we never queue frames (and latency)
/// nor copy frames nobody processes. The thread publishes immutable snapshots
/// (<see cref="DetectionSnapshot"/>), which the main thread gives to the
/// players and their meters in <see cref="_Process"/>.
/// </para>
/// <para>
/// Until 2026-12-29 the controls came from the body pose (RTMO and RTMPose,
/// see <see cref="PoseFollower"/> and <see cref="SwimMeter"/>), which was not
/// reliable enough when playing (TODO.md, section 11). Now YOLOX finds the head
/// and the hands in every picture, and <see cref="HandTracker"/> leaves out
/// what is no hand of the player.
/// </para>
/// <para>
/// One or two players swim together (see <see cref="SetPlayerCount"/>). With
/// two, each plays in their own half of the camera picture: the player on the
/// left of the mirrored picture is player 0 (see <see cref="PlayerSplit"/>).
/// The game (GDScript) uses only the plain getters, which take the player.
/// </para>
/// </remarks>
public partial class VisionService : Node
{
    public enum ServiceStatus
    {
        Disabled,
        SearchingCamera,
        LoadingModels,
        Running,
        NoCamera,
        ModelsMissing,
        Failed,
    }

    public const string HandModelPath = "res://scenes/vision/yolox/model/yolox_n_body_head_hand_Nx3xHxW.onnx";

    /// <summary>How long to wait for the camera feeds to appear, in seconds.</summary>
    private const double _cameraSearchTimeout = 5.0;

    /// <summary>Once a feed appeared, how long to wait for more, in seconds.</summary>
    private const double _graceAfterFirstFeed = 1.0;

    /// <summary>Set to false before the node enters the tree to run without the camera.</summary>
    [Export]
    public bool UseCamera = true;

    /// <summary>Which of the compatible cameras to use.</summary>
    [Export]
    public int CameraIndex = 0;

    /// <summary>The threads of the detector.</summary>
    [Export]
    public int Threads = 2;

    /// <summary>
    /// Print the head and hands of each player, their lift and their bank,
    /// this many times a second (see <see cref="LogPose"/>); 0 prints
    /// nothing. Only numbers go to the log, no pictures, and no recording is
    /// made.
    /// </summary>
    [Export]
    public double LogPoseRate = 0.0;

    /// <summary>The numbers of this game, for finding out why the controls did not follow (or null yet).</summary>
    private VisionLog? _log;
    private bool _logFailed;
    private double _logFlushedAt;

    /// <summary>The pictures the camera gave since the last detection, and how long the last copy took.</summary>
    private int _cameraFrames;
    private double _copyMs;

    /// <summary>When the players were printed the last time.</summary>
    private double _poseLoggedAt = double.NegativeInfinity;

    public ServiceStatus Status { get; private set; } = ServiceStatus.Disabled;

    public string StatusMessage { get; private set; } = "";

    public CameraTexture? CameraTexture { get; private set; }

    /// <summary>How many players swim (1 or 2).</summary>
    public int PlayerCount { get; private set; } = 1;

    /// <summary>The strokes, jumps and the bank of each player.</summary>
    private readonly HandMeter[] _meters = { new(), new() };
    private readonly HandTracker _tracker = new();

    /// <summary>When each player was seen the last time.</summary>
    private readonly double[] _seenAt = { double.NegativeInfinity, double.NegativeInfinity };

    /// <summary>The recording of the vision (see dev/movement/), or null.</summary>
    private VisionRecorder? _recorder;

    /// <summary>How many detections a second came lately (smoothed).</summary>
    private double _poseRate;

    /// <summary>The camera frames to save as pictures while recording with frames, or null.</summary>
    private BlockingCollection<(byte[] Rgb, int Width, int Height, string Path)>? _frameQueue;
    private Thread? _frameWriter;
    private string _framesDirectory = "";
    private int _framesSaved;

    private readonly Stopwatch _clock = Stopwatch.StartNew();

    /// <summary>Seconds on the clock of the frame timestamps.</summary>
    public double Now => _clock.Elapsed.TotalSeconds;

    /// <summary>The heads and the hands which YOLOX found in a frame, in frame pixels (not mirrored).</summary>
    public sealed class DetectionSnapshot
    {
        public double Timestamp { get; init; }
        public int Width { get; init; }
        public int Height { get; init; }
        public double InferenceMs { get; init; }
        public IReadOnlyList<Detection> Heads { get; init; } = Array.Empty<Detection>();
        public IReadOnlyList<Detection> Hands { get; init; } = Array.Empty<Detection>();
    }

    private DetectionSnapshot? _latest;
    private DetectionSnapshot? _consumed;

    /// <summary>The latest detections, or null before the first ones.</summary>
    public DetectionSnapshot? Latest => Volatile.Read(ref _latest);

    private CameraFeed? _feed;

    /// <summary>
    /// The camera read by ourselves, on Linux: the feed of Godot then only tells its
    /// name and stays off (see <see cref="LinuxCamera"/>).
    /// </summary>
    private LinuxCamera? _linuxCamera;

    /// <summary>The camera extension on Windows (see <see cref="StartCameraExtension"/>), or null.</summary>
    private GodotObject? _cameraExtension;

    /// <summary>
    /// Why there may be no camera: "unsupported" (on Windows without the camera
    /// extension), "denied" (Windows does not allow the camera), or "" otherwise.
    /// </summary>
    private string _noCameraReason = "";

    /// <summary>
    /// The chroma plane of a feed which delivers its frames as two planes (Y and
    /// CbCr, e.g., on macOS); <see cref="CameraTexture"/> then holds the Y plane.
    /// </summary>
    private CameraTexture? _cbcrTexture;

    /// <summary>The frames of a two-plane feed converted to RGB, for the preview.</summary>
    private ImageTexture? _preview;

    /// <summary>Try to activate the feed again at this time, see <see cref="RetryActivation"/>.</summary>
    private double _nextActivationAttempt = double.NaN;

    /// <summary>Try to activate an inactive feed again every this many seconds.</summary>
    private const double _activationRetryPeriod = 3.0;

    /// <summary>Convert the two-plane frames down to at most this width.</summary>
    private const int _maxYcbcrWidth = 640;

    private double _searchStarted = double.NaN;
    private double _firstFeedAt = double.NaN;

    /// <summary>Whether we kept the full frame rate of the camera once it streamed.</summary>
    private bool _fullFrameRateKept;

    /// <summary>Hand the camera frames over to the detector thread.</summary>
    private sealed class FrameSlot
    {
        public volatile bool Requested;
        public readonly AutoResetEvent Ready = new(false);
        private readonly object _lock = new();
        private Frame? _pending;

        public void Put(Frame frame)
        {
            lock (_lock)
            {
                _pending = frame;
            }

            Requested = false;
            Ready.Set();
        }

        public Frame? Take()
        {
            lock (_lock)
            {
                var frame = _pending;
                _pending = null;
                return frame;
            }
        }
    }

    private Thread? _detectorThread;
    private volatile bool _running;

    /// <summary>Whether we shut down (see <see cref="Shutdown"/>): no more frames are taken.</summary>
    private bool _shutDown;
    private readonly FrameSlot _slot = new();

    public override void _Ready()
    {
        if (!UseCamera)
        {
            // i18n: shown under the camera picture
            SetStatus(ServiceStatus.Disabled, "The camera is switched off.");
            return;
        }

        if (!FileAccess.FileExists(HandModelPath))
        {
            SetStatus(ServiceStatus.ModelsMissing, $"The model {HandModelPath} is missing; run `git lfs pull`.");
            return;
        }

        CameraServer.MonitoringFeeds = true;
        if (OS.GetName() == "Windows")
        {
            StartCameraExtension();
        }

        _searchStarted = Now;
        // i18n: shown under the camera picture
        SetStatus(ServiceStatus.SearchingCamera, "Looking for a camera...");
    }

    /// <summary>Whether the camera rests (see <see cref="PauseCamera"/>).</summary>
    private bool _paused;

    /// <summary>
    /// Let the camera rest, or go on: while the loading screen draws its frames by
    /// hand (LoadingCover), no camera frame may arrive in the middle of them.
    /// </summary>
    public void PauseCamera(bool paused)
    {
        if (_paused == paused || _shutDown)
        {
            return;
        }

        _paused = paused;
        if (_feed == null)
        {
            return;
        }

        if (_linuxCamera != null || _ownCamera)
        {
            _linuxCamera?.Dispose();
            _linuxCamera = null;
            _nextActivationAttempt = paused ? double.NaN : Now;
            return;
        }

        _feed.FeedIsActive = !paused;
        if (!paused)
        {
            // NOTE (mristin):
            // The driver may reset the controls when the camera streams again.
            _fullFrameRateKept = false;
            _nextActivationAttempt = Now + _activationRetryPeriod;
        }
    }

    public override void _Process(double delta)
    {
        if (_paused)
        {
            return;
        }

        double now = Now;

        if (Status == ServiceStatus.SearchingCamera)
        {
            SearchCamera(now);
        }

        RetryActivation(now);
        TakeLinuxPicture();

        var snapshot = Latest;
        if (snapshot != null && !ReferenceEquals(snapshot, _consumed))
        {
            if (_consumed != null && snapshot.Timestamp > _consumed.Timestamp)
            {
                double rate = 1.0 / (snapshot.Timestamp - _consumed.Timestamp);
                _poseRate = _poseRate <= 0.0 ? rate : _poseRate * 0.9 + rate * 0.1;
            }

            _consumed = snapshot;
            Consume(snapshot);
        }
    }

    private void Consume(DetectionSnapshot snapshot)
    {
        var signals = new float[PlayerCount][];
        var seen = new HandSignals[PlayerCount];
        float unit = float.IsNaN(_meters[0].Unit) ? 0.25f * snapshot.Height : _meters[0].Unit;
        float smallest = unit;
        float largest = unit;
        for (int i = 1; i < PlayerCount; i++)
        {
            float other = float.IsNaN(_meters[i].Unit) ? unit : _meters[i].Unit;
            smallest = Math.Min(smallest, other);
            largest = Math.Max(largest, other);
        }

        var hands = _tracker.Observe(
            snapshot.Timestamp, snapshot.Hands, unit, smallest, largest);
        for (int i = 0; i < PlayerCount; i++)
        {
            var meter = _meters[i];
            seen[i] = HandAssignment.Assign(
                snapshot.Heads, hands, snapshot.Width, i, PlayerCount, meter.Left, meter.Right);
            meter.Observe(snapshot.Timestamp, seen[i], snapshot.Height);
            signals[i] = VisionRecorder.SignalsOf(meter);
            if (!seen[i].IsEmpty)
            {
                _seenAt[i] = snapshot.Timestamp;
            }
        }

        WriteLog(snapshot, seen, signals);
        if (LogPoseRate > 0.0 && snapshot.Timestamp - _poseLoggedAt >= 1.0 / LogPoseRate)
        {
            _poseLoggedAt = snapshot.Timestamp;
            for (int i = 0; i < PlayerCount; i++)
            {
                LogPose(snapshot, i);
            }
        }

        _recorder?.RecordHands(snapshot.Timestamp, snapshot.InferenceMs, seen, signals);
    }

    /// <summary>Write this detection into the log of the vision (see <see cref="VisionLog"/>).</summary>
    private void WriteLog(DetectionSnapshot snapshot, HandSignals[] seen, float[][] signals)
    {
        if (_logFailed)
        {
            return;
        }

        try
        {
            _log ??= new VisionLog(ProjectSettings.GlobalizePath("user://vision"));
            for (int i = 0; i < PlayerCount; i++)
            {
                _log.Write(
                    snapshot.Timestamp, i, (Now - snapshot.Timestamp) * 1000.0, snapshot.InferenceMs, _cameraFrames,
                    _copyMs, Engine.GetFramesPerSecond(), snapshot.Heads, snapshot.Hands, seen[i], signals[i]);
            }

            _cameraFrames = 0;
            if (Now - _logFlushedAt > 2.0)
            {
                _logFlushedAt = Now;
                _log.Flush();
            }
        }
        catch (Exception exception) when (exception is System.IO.IOException or UnauthorizedAccessException)
        {
            // A full disk must not stop the game.
            _logFailed = true;
            GD.PushWarning($"The vision is not logged: {exception.Message}");
        }
    }

    /// <summary>
    /// Print one line about the player, e.g.: <c>Pose: t=12.34 p=0 unit=120
    /// head=0.61 effort=+0.40 up=0 high=0 strokes=5 jumps=1 left=+0.10 right=nan bank=-0.65</c>.
    /// </summary>
    private void LogPose(DetectionSnapshot snapshot, int i)
    {
        var meter = _meters[i];
        string Number(double value, string format) =>
            double.IsNaN(value) ? "nan" : value.ToString(format, CultureInfo.InvariantCulture);

        // NOTE (mristin):
        // Round first and put the sign ourselves: the custom formats of .NET
        // print a small negative number as "-+0.00".
        string Signed(double value)
        {
            if (double.IsNaN(value))
            {
                return "nan";
            }

            double rounded = Math.Round(value, 2);
            return (rounded < 0 ? "-" : "+") + Math.Abs(rounded).ToString("0.00", CultureInfo.InvariantCulture);
        }

        GD.Print(
            $"Pose: t={Number(snapshot.Timestamp, "0.00")} p={i}"
            + $" unit={Number(meter.Unit, "0")} head={Number(meter.HeadY, "0.00")}"
            + $" effort={Signed(meter.Effort)} up={(meter.IsUp ? 1 : 0)} high={(meter.IsHigh ? 1 : 0)}"
            + $" strokes={meter.Strokes} jumps={meter.Jumps}"
            + $" left={Signed(meter.LeftDrop)} right={Signed(meter.RightDrop)} bank={Signed(meter.Bank)}");
    }

    // ---------------------------------------------------------------------
    // The getters for GDScript
    // ---------------------------------------------------------------------

    public string GetStatus() => Status.ToString();

    public string GetStatusMessage() => StatusMessage;

    public bool IsRunning() => Status == ServiceStatus.Running;

    /// <summary>Why there may be no camera, see <see cref="_noCameraReason"/>.</summary>
    public string GetNoCameraReason() => _noCameraReason;

    public Texture2D? GetCameraTexture() => _preview ?? (Texture2D?)CameraTexture;

    /// <summary>The size of the camera picture in pixels, or (640, 480) before the first frame.</summary>
    public Vector2 GetPictureSize()
    {
        var snapshot = Latest;
        return snapshot != null ? new Vector2(snapshot.Width, snapshot.Height) : new Vector2(640, 480);
    }

    /// <summary>Set how many players swim (1 or 2); each gets their half of the picture with two.</summary>
    public void SetPlayerCount(int count)
    {
        int clamped = Math.Clamp(count, 1, PlayerSplit.MaxPlayers);
        if (clamped == PlayerCount)
        {
            return;
        }

        PlayerCount = clamped;
        ResetPlayers();
    }

    public int GetPlayerCount() => PlayerCount;

    private static int Index(int player) => Math.Clamp(player, 0, PlayerSplit.MaxPlayers - 1);

    /// <summary>Whether the player was seen in the last half second.</summary>
    public bool HasPlayer(int player) => Now - _seenAt[Index(player)] < 0.5;

    /// <summary>A box of the frame in the mirrored picture, normalized.</summary>
    private Rect2 Mirrored(BoundingBox box, Vector2 size) =>
        new(1f - box.X2 / size.X, box.Y1 / size.Y, box.Width / size.X, box.Height / size.Y);

    /// <summary>
    /// The head and the hands of the player which the meter uses (a box the
    /// detector just missed stays for a moment), in the mirrored picture,
    /// normalized: "head", "left" and "right" (the player's own hands), each
    /// only if seen lately.
    /// </summary>
    public Godot.Collections.Dictionary GetBoxes(int player)
    {
        var boxes = new Godot.Collections.Dictionary();
        if (!HasPlayer(player))
        {
            return boxes;
        }

        var meter = _meters[Index(player)];
        var size = GetPictureSize();
        if (meter.Head is { } head)
        {
            boxes["head"] = Mirrored(head, size);
        }

        if (meter.Left is { } left)
        {
            boxes["left"] = Mirrored(left, size);
        }

        if (meter.Right is { } right)
        {
            boxes["right"] = Mirrored(right, size);
        }

        return boxes;
    }

    /// <summary>
    /// All the hands which the detector found lately (of all the players), as
    /// their centers in the mirrored picture, normalized; empty if none were
    /// found in the last 0.3 s.
    /// </summary>
    public Vector2[] GetHands()
    {
        var snapshot = Latest;
        if (snapshot == null || Now - snapshot.Timestamp > 0.3)
        {
            return Array.Empty<Vector2>();
        }

        var hands = new Vector2[snapshot.Hands.Count];
        for (int i = 0; i < hands.Length; i++)
        {
            var box = snapshot.Hands[i].Box;
            hands[i] = new Vector2(1f - box.CenterX / snapshot.Width, box.CenterY / snapshot.Height);
        }

        return hands;
    }

    /// <summary>
    /// Everything the detector found in the last picture, also what the controls
    /// pass over, for dev/vision/try_controls.gd: "kind" ("head" or "hand"), "box"
    /// (in the mirrored picture, normalized), "score" and "still" (a thing of the
    /// room, HandTracker); empty if the last
    /// picture is older than half a second.
    /// </summary>
    public Godot.Collections.Array<Godot.Collections.Dictionary> GetFound()
    {
        var found = new Godot.Collections.Array<Godot.Collections.Dictionary>();
        var snapshot = Latest;
        if (snapshot == null || Now - snapshot.Timestamp > 0.5)
        {
            return found;
        }

        var size = new Vector2(snapshot.Width, snapshot.Height);
        foreach (var (kind, detections) in new[] { ("head", snapshot.Heads), ("hand", snapshot.Hands) })
        {
            foreach (var one in detections)
            {
                found.Add(new Godot.Collections.Dictionary
                {
                    ["kind"] = kind,
                    ["box"] = Mirrored(one.Box, size),
                    ["score"] = one.Score,
                    ["passed_over"] = ReferenceEquals(detections, snapshot.Hands)
                        && _tracker.PassedOver.Exists(thing => thing.Box.Equals(one.Box)),
                });
            }
        }

        return found;
    }

    /// <summary>Expose each picture so long (milliseconds; 0: as the camera likes); false if it can not.</summary>
    /// <remarks>
    /// Below 0, the camera may also expose longer than a picture of 30 a second allows,
    /// in dim light (as in Bird Dog): brighter, but fewer pictures.
    /// </remarks>
    public bool SetExposure(double milliseconds, int gain)
    {
        if (_feed == null)
        {
            return false;
        }

        foreach (string device in LinuxCameraControls.DevicesOf(_feed.GetName()))
        {
            LinuxCameraControls.TrySet(device, LinuxCameraControls.DynamicFrameRate, milliseconds < 0.0 ? 1 : 0);
        }

        return SetExposureTime(milliseconds, gain);
    }

    private bool SetExposureTime(double milliseconds, int gain) =>
        _feed != null && LinuxCameraControls.SetExposure(_feed.GetName(), milliseconds, gain);

    /// <summary>The score from which on a hand is taken for a new one (a weaker one only goes on).</summary>
    public float GetNewHandScore() => HandAssignment.NewHandScore;

    /// <summary>How many strokes (the head through the swim band, upwards) the player did so far.</summary>
    public int GetStrokes(int player) => _meters[Index(player)].Strokes;

    /// <summary>How many jumps (the head above the jump line) the player did so far.</summary>
    public int GetJumps(int player) => _meters[Index(player)].Jumps;

    /// <summary>Whether the head of the player came out above the swim band, and is not yet back below it.</summary>
    public bool IsUp(int player) => _meters[Index(player)].IsUp;

    /// <summary>Whether the player holds the head above the jump line now.</summary>
    public bool IsHigh(int player) => _meters[Index(player)].IsHigh;

    /// <summary>How long the player has held the head up, in seconds; 0 when down.</summary>
    public double GetHold(int player) => _meters[Index(player)].Hold;

    /// <summary>How hard the player swims, in [0, 1]: how often the head goes through the swim band.</summary>
    public float GetEffort(int player) => _meters[Index(player)].Effort;

    /// <summary>How high the head is now against its last seconds, in [-1, 1], positive up.</summary>
    public float GetHeadLift(int player) => _meters[Index(player)].HeadLift;

    /// <summary>The bank in [-1, 1] by the hands at the height of the head; positive turns the dolphin to the right.</summary>
    public float GetBank(int player) => _meters[Index(player)].Bank;

    /// <summary>The roll of the hands, without the dead zone; NaN when not seen.</summary>
    public float GetRoll(int player) => _meters[Index(player)].Roll;

    /// <summary>
    /// The lines for the head, normalized to the picture (0 top, 1 bottom):
    /// the upper (x) and the lower (y) edge of the swim band, and the jump line (z).
    /// They are the thresholds of the decision; the band is thinner for a player
    /// farther away.
    /// </summary>
    public Vector3 GetHeadLines(int player)
    {
        var meter = _meters[Index(player)];
        return new Vector3(meter.BandTop, meter.BandBottom, meter.Settings.JumpLine);
    }

    /// <summary>The middle of the head of the player, normalized to the picture's height (0 top); NaN when not seen.</summary>
    public float GetHeadY(int player) => _meters[Index(player)].HeadY;

    /// <summary>How long the latest detection took, in milliseconds.</summary>
    public double GetInferenceMs() => Latest?.InferenceMs ?? 0.0;

    /// <summary>How many times a second the detections come now.</summary>
    public double GetPoseRate() => _poseRate;

    /// <summary>Forget the players, e.g., when they change.</summary>
    public void ResetPlayers()
    {
        for (int i = 0; i < PlayerSplit.MaxPlayers; i++)
        {
            _meters[i].Reset();
            _seenAt[i] = double.NegativeInfinity;
        }
    }

    // ---------------------------------------------------------------------
    // The recording
    // ---------------------------------------------------------------------

    /// <summary>
    /// Record what the vision measures into <paramref name="path"/> (as JSON
    /// lines, see <see cref="VisionRecorder"/>); with <paramref name="frames"/>,
    /// also save every camera frame as a picture into
    /// <c>&lt;recording&gt;.frames/</c> (00001.jpg, ...). Return whether it started.
    /// </summary>
    /// <remarks>
    /// The pictures are only for developing the vision (see
    /// <c>--record --frames</c>): the game never saves them.
    /// </remarks>
    public bool StartRecording(string path, bool frames, string note)
    {
        StopRecording();
        try
        {
            string global = ProjectSettings.GlobalizePath(path);
            _recorder = new VisionRecorder(global);
            var size = GetPictureSize();
            _recorder.RecordStart(Now, (int)size.X, (int)size.Y, PlayerCount, note);
            if (frames)
            {
                StartFrameWriter(System.IO.Path.ChangeExtension(global, null) + ".frames");
            }

            return true;
        }
        catch (Exception exception)
        {
            GD.PushError($"Could not record into {path}: {exception.Message}");
            _recorder = null;
            return false;
        }
    }

    private void StartFrameWriter(string directory)
    {
        System.IO.Directory.CreateDirectory(directory);
        _framesDirectory = directory;
        _framesSaved = 0;

        // NOTE (mristin):
        // Encoding a picture takes a few milliseconds, so a thread of its own
        // does it; if it falls behind, we rather drop frames than the vision.
        var queue = new BlockingCollection<(byte[] Rgb, int Width, int Height, string Path)>(boundedCapacity: 90);
        _frameQueue = queue;
        _frameWriter = new Thread(() =>
        {
            foreach (var (rgb, width, height, file) in queue.GetConsumingEnumerable())
            {
                var image = Image.CreateFromData(width, height, false, Image.Format.Rgb8, rgb);
                image.SaveJpg(file, 0.9f);
            }
        })
        {
            Name = "Frame writer",
            IsBackground = true,
            Priority = ThreadPriority.BelowNormal,
        };
        _frameWriter.Start();
    }

    /// <summary>Save the camera frame as a picture, if we record with frames.</summary>
    private void SaveFrame(Frame frame)
    {
        if (_frameQueue == null || _recorder == null)
        {
            return;
        }

        int index = _framesSaved + 1;
        string file = $"{_framesDirectory}/{index:00000}.jpg";
        if (_frameQueue.TryAdd((frame.Rgb, frame.Width, frame.Height, file)))
        {
            _framesSaved = index;
            _recorder.RecordFrame(frame.Timestamp, index);
        }
    }

    /// <summary>Label what the player is asked to do from now on in the recording.</summary>
    public void SetRecordingLabel(string label)
    {
        if (_recorder != null)
        {
            _recorder.Label = label;
        }
    }

    /// <summary>Mark this moment in the recording, e.g., when the player was called to do a superman.</summary>
    public void MarkRecording(string name) => _recorder?.RecordMark(Now, name);

    /// <summary>Stop recording, and return how many lines were recorded.</summary>
    public int StopRecording()
    {
        if (_recorder == null)
        {
            return 0;
        }

        if (_frameQueue != null)
        {
            _frameQueue.CompleteAdding();
            _frameWriter?.Join();
            _frameQueue.Dispose();
            _frameQueue = null;
            _frameWriter = null;
        }

        int lines = _recorder.Lines;
        _recorder.Dispose();
        _recorder = null;
        return lines;
    }

    // ---------------------------------------------------------------------
    // The camera
    // ---------------------------------------------------------------------

    /// <summary>
    /// Load CameraServerExtension, which provides the camera feeds on Windows,
    /// where Godot 4.6 implements no camera (see
    /// addons/CameraServerExtension/CameraServerExtension.gdextension).
    /// </summary>
    /// <remarks>
    /// The extension must be created after <see cref="CameraServer.MonitoringFeeds"/>
    /// is set, and must live as long as its feeds are in use.
    /// </remarks>
    private void StartCameraExtension()
    {
        // NOTE (mristin):
        // The packaging puts the extension next to the executable; in the
        // editor, it stays in the project.
        string directory = OS.HasFeature("editor")
            ? ProjectSettings.GlobalizePath("res://addons/CameraServerExtension")
            : OS.GetExecutablePath().GetBaseDir();
        string path = directory.PathJoin("CameraServerExtension.gdextension");
        if (!System.IO.File.Exists(path))
        {
            GD.PushWarning($"The camera extension {path} is missing; there is no camera on Windows without it.");
            _noCameraReason = "unsupported";
            return;
        }

        var status = GDExtensionManager.LoadExtension(path);
        if (status != GDExtensionManager.LoadStatus.Ok && status != GDExtensionManager.LoadStatus.AlreadyLoaded)
        {
            GD.PushWarning($"The camera extension {path} did not load: {status}.");
            _noCameraReason = "unsupported";
            return;
        }

        if (!ClassDB.ClassExists("CameraServerExtension"))
        {
            GD.PushWarning($"The camera extension {path} loaded, but provides no CameraServerExtension.");
            _noCameraReason = "unsupported";
            return;
        }

        _cameraExtension = ClassDB.Instantiate("CameraServerExtension").AsGodotObject();
        GD.Print($"Loaded the camera extension {path}.");
        if (_cameraExtension != null && !_cameraExtension.Call("permission_granted").AsBool())
        {
            _noCameraReason = "denied";
        }
    }

    /// <summary>
    /// Whether a feed comes from CameraServerExtension, whose formats must be
    /// called by name: the methods of <see cref="CameraFeed"/> do not reach them.
    /// </summary>
    private static bool IsExtensionFeed(CameraFeed feed) => feed.GetClass() == "CameraFeedExtension";

    private static Godot.Collections.Array GetFormats(CameraFeed feed) =>
        IsExtensionFeed(feed) ? feed.Call("get_formats").AsGodotArray() : feed.GetFormats();

    private static void SetFormat(CameraFeed feed, int index)
    {
        var parameters = new Godot.Collections.Dictionary();
        if (IsExtensionFeed(feed))
        {
            feed.Call("set_format", index, parameters);
        }
        else
        {
            feed.SetFormat(index, parameters);
        }
    }

    private void SearchCamera(double now)
    {
        int count = CameraServer.GetFeedCount();
        if (count > 0 && double.IsNaN(_firstFeedAt))
        {
            _firstFeedAt = now;
        }

        bool timeout = now - _searchStarted > _cameraSearchTimeout;
        bool graceOver = !double.IsNaN(_firstFeedAt) && now - _firstFeedAt > _graceAfterFirstFeed;
        if (!timeout && !graceOver)
        {
            return;
        }

        var candidates = new List<(CameraFeed Feed, int Format)>();
        for (int i = 0; i < count; i++)
        {
            CameraFeed feed = CameraServer.GetFeed(i);
            int format = FindFormat(feed);
            if (format >= 0)
            {
                candidates.Add((feed, format));
            }
        }

        GD.Print($"The camera server reports {count} feed(s), {candidates.Count} compatible.");

        if (candidates.Count == 0)
        {
            // i18n: shown under the camera picture (the texts are translated in camera_panel.gd)
            SetStatus(
                ServiceStatus.NoCamera,
                _noCameraReason switch
                {
                    "unsupported" => "The camera does not work on Windows without the camera extension.",
                    "denied" => "Windows does not allow the camera (Settings, Privacy, Camera).",
                    _ => count == 0 ? "No camera found." : "No camera supports 640x480, which the vision needs.",
                }
            );
            return;
        }

        var (chosen, formatIndex) = candidates[Math.Clamp(CameraIndex, 0, candidates.Count - 1)];
        StartCamera(chosen, formatIndex);
    }

    /// <summary>
    /// Find the 640x480 format, preferring YUYV; return -1 if there is none, and
    /// <see cref="_anyFormat"/> if the feed lists no formats at all.
    /// </summary>
    /// <remarks>
    /// Godot lists the formats only on Linux; elsewhere (e.g., on macOS) the feed
    /// runs at the resolution of the system, which the pose letterboxes anyhow.
    /// </remarks>
    private static int FindFormat(CameraFeed feed)
    {
        var formats = GetFormats(feed);
        if (formats.Count == 0)
        {
            return _anyFormat;
        }

        int fallback = -1;
        for (int i = 0; i < formats.Count; i++)
        {
            var format = formats[i].AsGodotDictionary();
            int width = format.ContainsKey("width") ? format["width"].AsInt32() : 0;
            int height = format.ContainsKey("height") ? format["height"].AsInt32() : 0;
            string pixelFormat = format.ContainsKey("format") ? format["format"].AsString() : "";
            if (width != 640 || height != 480)
            {
                continue;
            }

            // NOTE (mristin):
            // V4L2 on Linux calls the format YUYV, Media Foundation on Windows YUY2.
            if (pixelFormat.StartsWith("YUYV") || pixelFormat.StartsWith("YUY2"))
            {
                return i;
            }

            fallback = fallback < 0 ? i : fallback;
        }

        return fallback;
    }

    /// <summary>The format index of a feed which lists no formats (see <see cref="FindFormat"/>).</summary>
    private const int _anyFormat = int.MaxValue;

    /// <summary>Keep the camera at its full frame rate in dim light, too (see <see cref="LinuxCameraControls"/>).</summary>
    private void KeepFullFrameRate()
    {
        if (_feed == null)
        {
            return;
        }

        // NOTE (mristin):
        // Only a nicety: whatever goes wrong, the camera runs as it would anyway.
        try
        {
            var devices = LinuxCameraControls.KeepFullFrameRate(_feed.GetName());
            if (devices.Count > 0)
            {
                GD.Print($"Switched off the dynamic frame rate of the camera on {string.Join(", ", devices)}.");
            }
        }
        catch (Exception exception)
        {
            GD.PushWarning($"Could not keep the full frame rate of the camera: {exception.Message}");
        }
    }

    private void StartCamera(CameraFeed feed, int formatIndex)
    {
        string description = formatIndex == _anyFormat
            ? $"{feed.GetName()}, the default format"
            : $"{feed.GetName()}, format #{formatIndex}: {GetFormats(feed)[formatIndex]}";
        GD.Print($"Starting the camera {description}");
        _feed = feed;
        if (formatIndex != _anyFormat)
        {
            SetFormat(_feed, formatIndex);
        }

        _ownCamera = StartLinuxCamera();
        if (!_ownCamera)
        {
            _feed.FeedIsActive = true;
            _nextActivationAttempt = Now + _activationRetryPeriod;
            KeepFullFrameRate();

            CameraTexture = new CameraTexture { CameraFeedId = _feed.GetId(), CameraIsActive = true };
            _cbcrTexture = new CameraTexture
            {
                CameraFeedId = _feed.GetId(),
                WhichFeed = CameraServer.FeedImage.CbcrImage,
                CameraIsActive = true,
            };
            _feed.FrameChanged += OnFrameChanged;
        }

        // i18n: shown under the camera picture
        SetStatus(ServiceStatus.LoadingModels, "Loading the models...");

        byte[] model = FileAccess.GetFileAsBytes(HandModelPath);
        int threads = Threads;
        _running = true;
        _detectorThread = new Thread(() => DetectorLoop(model, threads))
        {
            IsBackground = true,
            Name = "Heads and hands",
            Priority = ThreadPriority.BelowNormal,
        };
        _detectorThread.Start();
    }

    /// <summary>Whether we read the camera ourselves (also while it is off or gone).</summary>
    private bool _ownCamera;

    /// <summary>Start to read the camera of the feed ourselves; false if that does not work.</summary>
    private bool StartLinuxCamera()
    {
        if (_feed == null || !OperatingSystem.IsLinux())
        {
            return false;
        }

        _linuxCamera = LinuxCamera.Start(LinuxCameraControls.DevicesOf(_feed.GetName()), out string problem);
        if (_linuxCamera == null)
        {
            GD.Print($"Could not read the camera ourselves ({problem.TrimEnd(' ', ';')}).");
            return false;
        }

        _nextActivationAttempt = double.NaN;
        _fullFrameRateKept = false;
        GD.Print("Reading the camera ourselves.");
        return true;
    }

    /// <summary>Show the newest picture of our own camera, and give it to the detector if it waits.</summary>
    private void TakeLinuxPicture()
    {
        if (_linuxCamera == null)
        {
            // Off for a while, or unplugged: try again now and then.
            if (_ownCamera && Now >= _nextActivationAttempt && !StartLinuxCamera())
            {
                _nextActivationAttempt = Now + _activationRetryPeriod;
            }

            return;
        }

        if (_linuxCamera.Failure is { } failure)
        {
            GD.PushWarning($"The camera stopped: {failure}");
            _linuxCamera.Dispose();
            _linuxCamera = null;
            _nextActivationAttempt = Now + _activationRetryPeriod;
            return;
        }

        double from = Now;
        byte[]? rgb = _linuxCamera.Take(out int count);
        _cameraFrames += count;
        if (rgb == null)
        {
            return;
        }

        if (!_fullFrameRateKept)
        {
            // (With the first picture: a driver may reset the controls at the start.)
            _fullFrameRateKept = true;
            KeepFullFrameRate();
        }

        ShowPreview(rgb, LinuxCamera.Width, LinuxCamera.Height);
        bool forDetector = _slot.Requested;
        if (forDetector || _frameQueue != null)
        {
            var frame = new Frame(rgb, LinuxCamera.Width, LinuxCamera.Height, Now);
            SaveFrame(frame);
            if (forDetector)
            {
                _slot.Put(frame);
            }
        }

        _copyMs = (Now - from) * 1000.0;
    }

    /// <summary>Put the RGB8 picture into the texture of the preview.</summary>
    private void ShowPreview(byte[] rgb, int width, int height)
    {
        var preview = Image.CreateFromData(width, height, false, Image.Format.Rgb8, rgb);
        if (_preview == null || _preview.GetSize() != preview.GetSize())
        {
            _preview = ImageTexture.CreateFromImage(preview);
        }
        else
        {
            _preview.Update(preview);
        }
    }

    private void OnFrameChanged()
    {
        if (_shutDown || _paused)
        {
            return;
        }

        _cameraFrames++;
        if (!_fullFrameRateKept)
        {
            // NOTE (mristin):
            // Once more with the first frame: a driver may reset the controls when
            // the camera starts to stream.
            _fullFrameRateKept = true;
            KeepFullFrameRate();
        }

        if (CameraTexture == null || _feed == null)
        {
            return;
        }

        bool forDetector = _slot.Requested;
        bool twoPlanes = _feed.GetDatatype() == CameraFeed.FeedDataType.YcbcrSep;

        // NOTE (mristin):
        // While we save the frames, we take every frame of the camera, so
        // that the pictures are the whole video, not only what the vision saw.
        bool forFrames = _frameQueue != null;
        if (!forDetector && !twoPlanes && !forFrames)
        {
            return;
        }

        double copyFrom = Now;
        byte[] rgb;
        int width;
        int height;
        if (twoPlanes)
        {
            // NOTE (mristin):
            // A two-plane feed has no RGB texture, so we convert it ourselves, on
            // every frame, as the preview needs it, too.
            Image? luma = CameraTexture.GetImage();
            Image? chroma = _cbcrTexture?.GetImage();
            if (luma == null || luma.IsEmpty() || chroma == null || chroma.IsEmpty())
            {
                return;
            }

            (rgb, width, height) = YcbcrToRgb(luma, chroma, _maxYcbcrWidth);
            ShowPreview(rgb, width, height);
            if (!forDetector && !forFrames)
            {
                return;
            }
        }
        else
        {
            Image? image = CameraTexture.GetImage();
            if (image == null || image.IsEmpty())
            {
                return;
            }

            if (image.GetFormat() != Image.Format.Rgb8)
            {
                image.Convert(Image.Format.Rgb8);
            }

            rgb = image.GetData();
            width = image.GetWidth();
            height = image.GetHeight();
        }

        // NOTE (mristin):
        // We copy the raw bytes on the main thread so that the detector thread
        // never touches any engine objects.
        var frame = new Frame(rgb, width, height, Now);
        SaveFrame(frame);
        _copyMs = (Now - copyFrom) * 1000.0;
        if (forDetector)
        {
            _slot.Put(frame);
        }
    }

    /// <summary>Convert a Y plane and a CbCr plane of the camera to RGB8.</summary>
    private static (byte[] Rgb, int Width, int Height) YcbcrToRgb(Image luma, Image chroma, int maxWidth)
    {
        if (luma.GetFormat() != Image.Format.R8)
        {
            luma.Convert(Image.Format.R8);
        }

        if (chroma.GetFormat() != Image.Format.Rg8)
        {
            chroma.Convert(Image.Format.Rg8);
        }

        return YcbcrConverter.ToRgb(
            luma.GetData(), luma.GetWidth(), luma.GetHeight(),
            chroma.GetData(), chroma.GetWidth(), chroma.GetHeight(),
            maxWidth);
    }

    /// <summary>
    /// Activate the feed again if it did not start, which happens on macOS on the
    /// first start: the feed asks for the permission and stays off even when the
    /// players grant it.
    /// </summary>
    private void RetryActivation(double now)
    {
        if (_feed == null || _ownCamera || _feed.FeedIsActive || double.IsNaN(_nextActivationAttempt)
            || now < _nextActivationAttempt)
        {
            return;
        }

        _nextActivationAttempt = now + _activationRetryPeriod;
        GD.Print("The camera did not start; trying again (maybe the camera permission was just granted).");
        _feed.FeedIsActive = true;
        if (CameraTexture != null)
        {
            CameraTexture.CameraIsActive = true;
        }

        if (_cbcrTexture != null)
        {
            _cbcrTexture.CameraIsActive = true;
        }
    }

    /// <summary>Ask for the next camera frame and wait for it; null on a timeout or the exit.</summary>
    private Frame? NextFrame(FrameSlot slot)
    {
        slot.Requested = true;
        if (!slot.Ready.WaitOne(500) || !_running)
        {
            return null;
        }

        return slot.Take();
    }

    private void DetectorLoop(byte[] model, int threads)
    {
        YoloxHeadDetector? detector = null;
        try
        {
            detector = new YoloxHeadDetector(model, threads: threads);
            Callable.From(() => SetStatus(ServiceStatus.Running, "")).CallDeferred();
            var clock = new Stopwatch();
            while (_running)
            {
                var frame = NextFrame(_slot);
                if (frame == null)
                {
                    continue;
                }

                clock.Restart();
                var heads = new List<Detection>();
                detector.Detect(frame, heads);
                var hands = new List<Detection>(detector.Hands);
                double headsMs = clock.Elapsed.TotalMilliseconds;
                Volatile.Write(ref _latest, new DetectionSnapshot
                {
                    Timestamp = frame.Timestamp,
                    Width = frame.Width,
                    Height = frame.Height,
                    InferenceMs = headsMs,
                    Heads = heads,
                    Hands = hands,
                });
            }
        }
        catch (Exception exception)
        {
            GD.PushError($"The vision failed: {exception}");
            string message = $"The vision failed: {exception.Message}";
            Callable.From(() => SetStatus(ServiceStatus.Failed, message)).CallDeferred();
        }
        finally
        {
            detector?.Dispose();
        }
    }

    private void SetStatus(ServiceStatus status, string message)
    {
        Status = status;
        StatusMessage = message;
        GD.Print($"Vision: {status}: {message}");
    }

    public override void _Notification(int what)
    {
        if (what == NotificationWMCloseRequest)
        {
            Shutdown();
        }
    }

    public override void _ExitTree() => Shutdown();

    /// <summary>
    /// Stop the camera, the detector thread and the recording; call it before
    /// quitting, so that no camera frame arrives while the engine shuts down.
    /// Calling it again does nothing.
    /// </summary>
    public void Shutdown()
    {
        if (_shutDown)
        {
            return;
        }

        _shutDown = true;
        StopRecording();
        _running = false;
        _slot.Ready.Set();
        _log?.Dispose();
        _log = null;
        _logFailed = true;
        _detectorThread?.Join(2000);
        _detectorThread = null;

        _linuxCamera?.Dispose();
        _linuxCamera = null;
        if (_feed != null)
        {
            if (!_ownCamera)
            {
                _feed.FrameChanged -= OnFrameChanged;
                _feed.FeedIsActive = false;
            }

            _feed = null;
        }

        if (CameraTexture != null)
        {
            CameraTexture.CameraIsActive = false;
        }

        if (_cbcrTexture != null)
        {
            _cbcrTexture.CameraIsActive = false;
        }

        // NOTE (mristin):
        // The extension removes its feeds when it is freed, so it goes last.
        _cameraExtension = null;
    }
}
