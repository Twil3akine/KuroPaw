using System;
using System.Drawing;
using System.IO;
using System.Linq;
using static System.Math;

namespace KuroPaw.Tests;

internal static class Behavior
{
    private static readonly Rectangle Screen = new(0, 0, 1920, 1080);
    private static readonly Point Origin = new(960, 540);

    internal static void Check(bool condition, string message)
    {
        if (!condition) throw new InvalidOperationException(message);
    }

    internal static void Run()
    {
        Directions();
        Gestures();
        Yarn();
        Files();
        Sound();
    }

    private static void Directions()
    {
        foreach (var pointer in new[] { PointerMark.Standard, PointerMark.Dot, PointerMark.Paw, PointerMark.Yarn })
        for (int i = 0; i < 16; i++)
        {
            double angle = i * PI / 8;
            var o = new Options { Pointer = pointer, NapDelay = 5 };
            var m = new Motion(-1.215);
            for (int n = 80; n > 0; n--)
            {
                var position = new Point(Origin.X - (int)Round(6 * n * Sin(angle)), Origin.Y - (int)Round(6 * n * Cos(angle)));
                m.Sample(-n * 0.015, position, Screen, o, 1);
            }
            var stop = m.Sample(0, Origin, Screen, o, 1);
            Check(Abs(Curves.Angle(stop.Pose.Yaw - angle)) < 0.02, "Direction of travel");
            for (int n = 1; n <= 420; n++)
            {
                double now = n / 60.0;
                if (n == 2) Check(m.Buttons(1, now) == Cue.Left, "Left sound");
                if (n == 3) m.Buttons(0, now);
                if (n == 28) Check(m.Buttons(2, now) == Cue.Right, "Right sound");
                if (n == 29) m.Buttons(0, now);
                if (n == 55) m.Scroll(-120, now);
                var sample = m.Sample(now, Origin, Screen, o, 1);
                Check(sample.Frame == stop.Frame && sample.Pose.Yaw == stop.Pose.Yaw, "Footprint changed at rest");
                if (n == 8) Check(sample.Pose.Tap == 1 && sample.Pose.Paw == -1, "Left paw");
                if (n == 34) Check(sample.Pose.Tap == 1 && sample.Pose.Paw == 1, "Right paw");
                if (n == 60) Check(sample.Pose.Tuck > 0 && sample.Pose.Roll < 0, "Roll");
                if (n == 160) Check(sample.Pose.Sit == 1, "Sitting");
                if (n == 265) Check(sample.Pose.Relax == 1 && sample.Pose.Sleep == 0, "Resting");
                if (n == 420) Check(sample.Pose.Sleep == 1, "Napping");
            }
        }
        var f = new Follower();
        var settings = new Options { Size = 100, Gap = 0 };
        var near = f.Place(Origin, Screen, settings, 1);
        settings.Gap = 72;
        var far = f.Place(Origin, Screen, settings, 1);
        Check(Abs(Curves.Length(near.X - far.X, near.Y - far.Y) - 72) < 1.2, "Gap in pixels");
        var left = new Rectangle(-2560, -260, 2560, 1440);
        foreach (var p in new[] { left.Location, new Point(-1, 1179), new Point(-2540, 1170), new Point(-1, -260) })
        {
            var r = f.Place(p, left, settings, 1.5);
            Check(r.Width == 150 && left.Contains(r), "Mixed DPI and negative screen coordinates");
        }
        Console.WriteLine("PASS: 64 stop/click/roll/sit/sleep paths, spacing, screen edges and DPI.");
    }

    private static void Gestures()
    {
        var o = new Options { NapDelay = 0 };
        var m = new Motion(0);
        Check(m.Buttons(1, 0.01) == Cue.Left && m.Buttons(1, 0.02) == Cue.None, "Press once");
        m.Buttons(0, 0.03);
        Check(m.Buttons(1, 0.04) == Cue.Left, "Second rapid click");
        m.Scroll(120, 0.05);
        var held = m.Sample(0.4, Origin, Screen, o, 1);
        Check(held.Pose.Hold == 1 && held.Sound == Cue.None, "Hold overrides wheel");
        m.Buttons(0, 0.5);
        m.Buttons(4, 0.6);
        Check(m.Sample(0.7, Origin, Screen, o, 1).Pose.Paw == 0, "Middle click");
        m.Buttons(0, 0.71);
        m.Scroll(120, 1);
        Check(m.Sample(1.1, Origin, Screen, o, 1).Sound == Cue.Roll, "Wheel cue");
        m.Scroll(-120, 1.15);
        Check(m.Sample(1.2, Origin, Screen, o, 1).Sound == Cue.None, "Debounce roll");
        o.Quiet = true;
        m.Scroll(120, 2);
        var quiet = m.Sample(2.1, new Point(951, 512), Screen, o, 1);
        Check(quiet.Pose.Walk == 0 && quiet.Pose.Tuck == 0 && quiet.Sound == Cue.None, "Reduced motion");
        Check(m.Sample(100, Origin, Screen, o, 1).Pose.Sleep == 0, "Sleep disabled");
        o.Quiet = false;
        m = new Motion(0);
        m.Sample(0, Origin, Screen, o, 1);
        for (int i = 1; i <= 6; i++)
        {
            var sample = m.Sample(i * 0.03, new Point(960 + (i % 2) * 70, 540), Screen, o, 1);
            Check(sample.Sound == (i == 6 ? Cue.Meow : Cue.None), "Shake sound");
        }
        Check(m.Sample(0.9, Origin, Screen, o, 1).Pose.Dizzy == 1, "Tumble");
        Console.WriteLine("PASS: click edges, holds, scroll, reduced motion, shake and tumble.");
    }

    private static void Yarn()
    {
        for (int i = 0; i < 8; i++)
        {
            var m = new YarnMotion();
            double angle = i * PI / 4;
            m.Sample(0, new Point(Origin.X - (int)(90 * Sin(angle)), Origin.Y - (int)(90 * Cos(angle))), 1);
            var stop = m.Sample(0.05, Origin, 1);
            var moving = m.Sample(0.15, Origin, 1);
            var still = m.Sample(0.55, Origin, 1);
            Check(Abs(Curves.Angle(stop.Bearing - Atan2(-Cos(angle), -Sin(angle)))) < 0.01, "Thread bearing");
            Check(Abs(moving.Sway) > 0.1 && still.Sway == 0, "Damped thread");
            Check(stop.Roll == still.Roll && stop.Bearing == still.Bearing, "Yarn snapped at rest");
        }
        Console.WriteLine("PASS: yarn retains all eight directions and stops swaying.");
    }

    private static void Files()
    {
        string folder = Path.Combine(Path.GetTempPath(), "KuroPaw-" + Guid.NewGuid().ToString("N"));
        string file = Path.Combine(folder, "settings.xml");
        try
        {
            var o = Options.Load(file);
            Check(o.Pointer == PointerMark.Standard && o.PlaybackVolume == 30, "Safe defaults");
            o.Volume = 62;
            o.SoundEnabled = false;
            o.Pointer = PointerMark.Yarn;
            o.Eye = 2;
            o.Color = 6;
            o.IncludeInScreenshots = true;
            Check(o.Save(file), "Initial save");
            o = Options.Load(file);
            Check(o.PlaybackVolume == 0 && o.Volume == 62 && o.Color == 6 && o.Eye == 2 &&
                  o.Pointer == PointerMark.Yarn && o.IncludeInScreenshots, "Settings round-trip");
            o.SoundEnabled = true;
            Check(o.PlaybackVolume == 62, "Unmute");
            o.Volume = 0;
            o.SoundEnabled = true;
            Check(o.PlaybackVolume == 30, "Unmute at zero");
            o.Gap = -2;
            o.Size = 999;
            o.Color = 99;
            o.NapDelay = -1;
            Check(o.Save(file), "Update save");
            o = Options.Load(file);
            Check(o.Size == 112 && o.Gap == 0 && o.Color == 6 && o.NapDelay == 10, "Settings bounds");
            File.WriteAllText(file, "broken");
            Check(Options.Load(file).Size == 66, "Invalid settings fallback");
        }
        finally { if (Directory.Exists(folder)) Directory.Delete(folder, true); }
        Console.WriteLine("PASS: save, restore, invalid settings and mute.");
    }

    private static void Sound()
    {
        foreach (Cue cue in Enum.GetValues(typeof(Cue)))
        {
            if (cue == Cue.None) continue;
            var full = Effects.Samples(cue, 100);
            var half = Effects.Samples(cue, 50);
            Check(full.Length > 4800 && full.Any(x => x != 0), "Embedded sound " + cue);
            Check(Effects.Samples(cue, 0).All(x => x == 0), "Mute " + cue);
            for (int i = 0; i < full.Length; i += 2)
                Check(BitConverter.ToInt16(half, i) == BitConverter.ToInt16(full, i) / 2, "Gain");
        }
        Check(!Effects.Samples(Cue.Left, 100).SequenceEqual(Effects.Samples(Cue.Right, 100)), "Distinct clicks");
        Console.WriteLine("PASS: five embedded WAVs, separate left/right sounds and sample gain.");
    }
}
