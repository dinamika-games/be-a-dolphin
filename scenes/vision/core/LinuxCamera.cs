using System;
using System.Collections.Concurrent;
using System.Collections.Generic;
using System.Runtime.InteropServices;
using System.Threading;

// NOTE (mristin):
// This file does not depend on Godot, so that we can unit-test the computer
// vision outside of the engine. See tests/BeADolphin.Tests.

namespace BeADolphin.Vision
{
    /// <summary>
    /// Read the pictures of a webcam on Linux (Video4Linux) on a thread of its own:
    /// 640x480, YUYV, converted to RGB8.
    /// </summary>
    /// <remarks>
    /// <para>
    /// Godot 4.6 reads the camera on Linux as well, but its thread writes each picture
    /// into the same <c>Image</c> which the renderer may just be reading: now and then
    /// the game crashed ("Index p_index = 0 is out of bounds (size() = 0)", twice on
    /// 2026-12-30). Here every picture has memory of its own, and only the caller's
    /// thread touches the engine.
    /// </para>
    /// <para>The numbers and the layouts are those of linux/videodev2.h on 64 bits.</para>
    /// </remarks>
    public sealed class LinuxCamera : IDisposable
    {
        public const int Width = 640;
        public const int Height = 480;

        private const uint _yuyv = 0x56595559;
        private const int _capture = 1;
        private const int _memoryMap = 1;
        private const int _bufferCount = 4;

        private const ulong _setFormat = 0xC0D05605;
        private const ulong _setParameters = 0xC0CC5616;
        private const ulong _requestBuffers = 0xC0145608;
        private const ulong _queryBuffer = 0xC0585609;
        private const ulong _queueBuffer = 0xC058560F;
        private const ulong _dequeueBuffer = 0xC0585611;
        private const ulong _streamOn = 0x40045612;
        private const ulong _streamOff = 0x40045613;

        private const int _readWriteNonBlocking = 0x802;
        private const short _pollIn = 1;
        private const int _tryAgain = 11;
        private const int _interrupted = 4;

        /// <summary>struct v4l2_buffer.</summary>
        [StructLayout(LayoutKind.Explicit, Size = 88)]
        private struct Buffer
        {
            [FieldOffset(0)] public uint Index;
            [FieldOffset(4)] public uint Type;
            [FieldOffset(8)] public uint BytesUsed;
            [FieldOffset(60)] public uint Memory;
            [FieldOffset(64)] public uint Offset;
            [FieldOffset(72)] public uint Length;
        }

        [StructLayout(LayoutKind.Sequential)]
        private struct PollDescriptor
        {
            public int Descriptor;
            public short Events;
            public short Returned;
        }

        [DllImport("libc", EntryPoint = "open", SetLastError = true)]
        private static extern int Open(string path, int flags);

        [DllImport("libc", EntryPoint = "close", SetLastError = true)]
        private static extern int Close(int descriptor);

        [DllImport("libc", EntryPoint = "ioctl", SetLastError = true)]
        private static extern int Ioctl(int descriptor, ulong request, int[] data);

        [DllImport("libc", EntryPoint = "ioctl", SetLastError = true)]
        private static extern int IoctlBuffer(int descriptor, ulong request, ref Buffer buffer);

        [DllImport("libc", EntryPoint = "mmap", SetLastError = true)]
        private static extern IntPtr Map(
            IntPtr at, nuint length, int protection, int flags, int descriptor, nint offset);

        [DllImport("libc", EntryPoint = "munmap", SetLastError = true)]
        private static extern int Unmap(IntPtr at, nuint length);

        [DllImport("libc", EntryPoint = "poll", SetLastError = true)]
        private static extern int Poll(ref PollDescriptor descriptors, nuint count, int milliseconds);

        private readonly int _descriptor;
        private readonly List<(IntPtr At, nuint Length)> _maps = new();
        private readonly ConcurrentBag<byte[]> _spare = new();
        private readonly int _stride;
        private Thread? _thread;
        private volatile bool _running = true;
        private byte[]? _latest;
        private int _count;

        /// <summary>Why the camera stopped giving pictures by itself (unplugged), or null.</summary>
        public volatile string? Failure;

        /// <summary>
        /// Start one of the devices (e.g., "/dev/video0"), the first that gives such pictures;
        /// null if none does, with the reasons in <paramref name="problem"/>.
        /// </summary>
        public static LinuxCamera? Start(IEnumerable<string> devices, out string problem)
        {
            problem = "";
            if (!OperatingSystem.IsLinux() || !Environment.Is64BitProcess)
            {
                problem = "not a 64-bit Linux";
                return null;
            }

            foreach (string device in devices)
            {
                int descriptor = -1;
                LinuxCamera? camera = null;
                try
                {
                    descriptor = Open(device, _readWriteNonBlocking);
                    if (descriptor < 0)
                    {
                        throw new InvalidOperationException($"open: error {Marshal.GetLastWin32Error()}");
                    }

                    camera = new LinuxCamera(descriptor);
                    camera.Stream();
                    return camera;
                }
                catch (Exception exception) when (exception is InvalidOperationException
                    or DllNotFoundException or EntryPointNotFoundException or MarshalDirectiveException)
                {
                    problem += $"{device}: {exception.Message}; ";
                    if (camera != null)
                    {
                        camera.Dispose();
                    }
                    else if (descriptor >= 0)
                    {
                        Close(descriptor);
                    }
                }
            }

            return null;
        }

        private LinuxCamera(int descriptor)
        {
            _descriptor = descriptor;
            _stride = Width * 2;

            // struct v4l2_format, 208 bytes: the type, 4 bytes to align, then struct v4l2_pix_format.
            var format = new int[52];
            format[0] = _capture;
            format[2] = Width;
            format[3] = Height;
            format[4] = unchecked((int)_yuyv);
            format[5] = 1;
            if (Ioctl(descriptor, _setFormat, format) != 0)
            {
                throw new InvalidOperationException($"no format: error {Marshal.GetLastWin32Error()}");
            }

            if (format[2] != Width || format[3] != Height || format[4] != unchecked((int)_yuyv))
            {
                throw new InvalidOperationException($"gives {format[2]}x{format[3]}, format {format[4]:X}");
            }

            _stride = Math.Max(_stride, format[6]);

            // struct v4l2_streamparm, 204 bytes: 30 pictures a second (a wish, no more).
            var parameters = new int[51];
            parameters[0] = _capture;
            parameters[3] = 1;
            parameters[4] = 30;
            Ioctl(descriptor, _setParameters, parameters);
        }

        private void Stream()
        {
            // struct v4l2_requestbuffers, 20 bytes.
            var request = new int[5];
            request[0] = _bufferCount;
            request[1] = _capture;
            request[2] = _memoryMap;
            if (Ioctl(_descriptor, _requestBuffers, request) != 0 || request[0] < 2)
            {
                throw new InvalidOperationException($"no buffers: error {Marshal.GetLastWin32Error()}");
            }

            for (uint i = 0; i < request[0]; i++)
            {
                var buffer = new Buffer { Index = i, Type = _capture, Memory = _memoryMap };
                if (IoctlBuffer(_descriptor, _queryBuffer, ref buffer) != 0)
                {
                    throw new InvalidOperationException($"no buffer {i}: error {Marshal.GetLastWin32Error()}");
                }

                // (Read and write, shared.)
                var at = Map(IntPtr.Zero, buffer.Length, 3, 1, _descriptor, (nint)buffer.Offset);
                if (at == new IntPtr(-1))
                {
                    throw new InvalidOperationException($"no memory: error {Marshal.GetLastWin32Error()}");
                }

                _maps.Add((at, buffer.Length));
                if (IoctlBuffer(_descriptor, _queueBuffer, ref buffer) != 0)
                {
                    throw new InvalidOperationException($"no queue: error {Marshal.GetLastWin32Error()}");
                }
            }

            if (Ioctl(_descriptor, _streamOn, new[] { _capture }) != 0)
            {
                throw new InvalidOperationException($"no stream: error {Marshal.GetLastWin32Error()}");
            }

            _thread = new Thread(Loop) { IsBackground = true, Name = "Camera" };
            _thread.Start();
        }

        /// <summary>
        /// The newest picture (RGB8, not mirrored), once; null if there is none since the
        /// last call. It is the caller's to keep. <paramref name="count"/> is how many pictures the
        /// camera gave since then.
        /// </summary>
        public byte[]? Take(out int count)
        {
            count = Interlocked.Exchange(ref _count, 0);
            return Interlocked.Exchange(ref _latest, null);
        }

        private void Loop()
        {
            try
            {
                var raw = new byte[_stride * Height];
                while (_running)
                {
                    var descriptor = new PollDescriptor { Descriptor = _descriptor, Events = _pollIn };
                    int ready = Poll(ref descriptor, 1, 200);
                    if (ready == 0 || (ready < 0 && Marshal.GetLastWin32Error() == _interrupted))
                    {
                        continue;
                    }

                    var buffer = new Buffer { Type = _capture, Memory = _memoryMap };
                    if (ready < 0 || IoctlBuffer(_descriptor, _dequeueBuffer, ref buffer) != 0)
                    {
                        int error = Marshal.GetLastWin32Error();
                        if (error == _tryAgain || error == _interrupted)
                        {
                            Thread.Sleep(2);
                            continue;
                        }

                        Failure = $"error {error}";
                        return;
                    }

                    // (A picture cut short, as at the start, is left out.)
                    bool whole = buffer.BytesUsed >= raw.Length && buffer.Index < _maps.Count;
                    if (whole)
                    {
                        Marshal.Copy(_maps[(int)buffer.Index].At, raw, 0, raw.Length);
                    }

                    if (IoctlBuffer(_descriptor, _queueBuffer, ref buffer) != 0)
                    {
                        Failure = $"error {Marshal.GetLastWin32Error()}";
                        return;
                    }

                    if (whole)
                    {
                        byte[] rgb = _spare.TryTake(out byte[]? spare) ? spare : new byte[Width * Height * 3];
                        ToRgb(raw, _stride, Width, Height, rgb);
                        Interlocked.Increment(ref _count);
                        // One which nobody took is written over next time.
                        if (Interlocked.Exchange(ref _latest, rgb) is { } missed)
                        {
                            _spare.Add(missed);
                        }
                    }
                }
            }
            catch (Exception exception)
            {
                Failure = exception.Message;
            }
        }

        /// <summary>Convert YUYV (two pixels in four bytes: Y0 U Y1 V) to RGB8, as Godot does.</summary>
        public static void ToRgb(byte[] yuyv, int stride, int width, int height, byte[] rgb)
        {
            int to = 0;
            for (int y = 0; y < height; y++)
            {
                int from = y * stride;
                for (int x = 0; x < width; x += 2, from += 4)
                {
                    int u = yuyv[from + 1] - 128;
                    int v = yuyv[from + 3] - 128;
                    int red = (3 * v) >> 1;
                    int green = (3 * u + 6 * v) >> 3;
                    int blue = (129 * u) >> 6;
                    for (int k = 0; k < 2; k++, to += 3)
                    {
                        int light = yuyv[from + 2 * k];
                        rgb[to] = (byte)Math.Clamp(light + red, 0, 255);
                        rgb[to + 1] = (byte)Math.Clamp(light - green, 0, 255);
                        rgb[to + 2] = (byte)Math.Clamp(light + blue, 0, 255);
                    }
                }
            }
        }

        public void Dispose()
        {
            _running = false;
            if (_thread != null && !_thread.Join(2000))
            {
                // It hangs in the driver: rather leave the memory to the end of the
                // process than take it away from under it.
                return;
            }

            _thread = null;
            Ioctl(_descriptor, _streamOff, new[] { _capture });
            foreach (var (at, length) in _maps)
            {
                Unmap(at, length);
            }

            _maps.Clear();
            Close(_descriptor);
        }
    }
}  // namespace BeADolphin.Vision
