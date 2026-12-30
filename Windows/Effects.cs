using System;
using System.Collections.Concurrent;
using System.IO;
using System.Runtime.InteropServices;
using System.Threading;

namespace KuroPaw;

internal sealed class Effects : IDisposable
{
    private readonly BlockingCollection<(Cue Sound, int Volume)> queue = new();
    private readonly Thread worker;
    private double readyAt, nextRoll, nextCall;

    internal Effects()
    {
        worker = new Thread(Playback) { IsBackground = true, Name = "KuroPaw audio" };
        worker.Start();
    }

    internal void Play(Cue cue, double now, int volume)
    {
        if (volume <= 0 || cue == Cue.None) return;
        if (cue == Cue.Roll)
        {
            if (now < readyAt || now < nextRoll) return;
            nextRoll = now + 1.2;
            readyAt = now + 0.32;
        }
        else if (cue == Cue.Chirp || cue == Cue.Meow)
        {
            if (now < readyAt || now < nextCall) return;
            nextCall = now + 3;
            readyAt = now + 0.41;
        }
        queue.Add((cue, volume));
    }

    internal void Preview(int volume)
    {
        if (volume > 0) queue.Add((Cue.Chirp, volume));
    }

    internal void Stop()
    {
        readyAt = nextRoll = nextCall = 0;
        queue.Add((Cue.None, 0));
    }

    // Scale only KuroPaw's own mono, 48 kHz, signed 16-bit PCM samples.
    internal static byte[] Samples(Cue cue, int volume)
    {
        using var source = typeof(Effects).Assembly.GetManifestResourceStream($"KuroPaw.{cue}.wav");
        using var reader = new BinaryReader(source);
        source.Position = 40;
        byte[] pcm = reader.ReadBytes(reader.ReadInt32());
        for (int i = 0; i < pcm.Length; i += 2)
        {
            short sample = (short)(pcm[i] | (pcm[i + 1] << 8));
            int level = sample * volume / 100;
            pcm[i] = (byte)level;
            pcm[i + 1] = (byte)(level >> 8);
        }
        return pcm;
    }

    private void Playback()
    {
        using var first = new Voice();
        using var second = new Voice();
        using var gesture = new Voice();
        bool alternate = false;
        foreach (var (sound, volume) in queue.GetConsumingEnumerable())
        {
            if (sound == Cue.None)
            {
                first.Stop();
                second.Stop();
                gesture.Stop();
                continue;
            }
            var voice = gesture;
            if (sound == Cue.Left || sound == Cue.Right)
            {
                voice = alternate ? first : second;
                alternate = !alternate;
            }
            voice.Play(Samples(sound, volume));
        }
    }

    public void Dispose()
    {
        queue.CompleteAdding();
        worker.Join(1000);
    }

    // Keep the native header and its data alive until waveOut returns the buffer.
    private sealed class Voice : IDisposable
    {
        [StructLayout(LayoutKind.Sequential, Pack = 2)]
        private struct Format
        {
            public ushort Type, Channels;
            public uint SampleRate, ByteRate;
            public ushort BlockAlign, Bits, Extra;
        }

        [StructLayout(LayoutKind.Sequential)]
        private struct Header
        {
            public IntPtr Data;
            public uint Length, Recorded;
            public IntPtr User;
            public uint Flags, Loops;
            public IntPtr Next, Reserved;
        }

        private static readonly int HeaderSize = Marshal.SizeOf<Header>();
        private IntPtr device, buffer;
        [DllImport("winmm.dll")]
        private static extern int waveOutOpen(out IntPtr device, uint id, ref Format format, IntPtr callback, IntPtr instance, uint flags);
        [DllImport("winmm.dll")]
        private static extern int waveOutPrepareHeader(IntPtr device, IntPtr header, int size);
        [DllImport("winmm.dll")]
        private static extern int waveOutWrite(IntPtr device, IntPtr header, int size);
        [DllImport("winmm.dll")]
        private static extern int waveOutReset(IntPtr device);
        [DllImport("winmm.dll")]
        private static extern int waveOutUnprepareHeader(IntPtr device, IntPtr header, int size);
        [DllImport("winmm.dll")]
        private static extern int waveOutClose(IntPtr device);

        internal void Play(byte[] samples)
        {
            Stop();
            if (buffer != IntPtr.Zero) return;
            if (device == IntPtr.Zero)
            {
                var format = new Format { Type = 1, Channels = 1, SampleRate = 48000, ByteRate = 96000, BlockAlign = 2, Bits = 16 };
                if (waveOutOpen(out device, uint.MaxValue, ref format, IntPtr.Zero, IntPtr.Zero, 0) != 0) return;
            }
            buffer = Marshal.AllocHGlobal(HeaderSize + samples.Length);
            var header = new Header { Data = buffer + HeaderSize, Length = (uint)samples.Length };
            Marshal.StructureToPtr(header, buffer, false);
            Marshal.Copy(samples, 0, header.Data, samples.Length);
            if (waveOutPrepareHeader(device, buffer, HeaderSize) != 0)
            {
                Marshal.FreeHGlobal(buffer);
                buffer = IntPtr.Zero;
                Dispose();
            }
            else if (waveOutWrite(device, buffer, HeaderSize) != 0) Dispose();
        }

        internal void Stop()
        {
            if (buffer == IntPtr.Zero) return;
            waveOutReset(device);
            if (waveOutUnprepareHeader(device, buffer, HeaderSize) != 0) return;
            Marshal.FreeHGlobal(buffer);
            buffer = IntPtr.Zero;
        }

        public void Dispose()
        {
            Stop();
            if (device != IntPtr.Zero && waveOutClose(device) == 0) device = IntPtr.Zero;
        }
    }
}
