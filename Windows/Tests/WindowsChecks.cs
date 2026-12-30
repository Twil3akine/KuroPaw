using System;
using System.Diagnostics;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Imaging;
using System.IO;
using System.Linq;
using System.Runtime.InteropServices;
using System.Threading;
using System.Windows.Forms;
using static KuroPaw.Tests.Behavior;

namespace KuroPaw.Tests;

internal static class WindowsChecks
{
    [StructLayout(LayoutKind.Sequential)]
    private struct Rect { internal int Left, Top, Right, Bottom; }

    [DllImport("user32.dll")] private static extern bool GetWindowRect(IntPtr window, out Rect rect);
    [DllImport("user32.dll")] private static extern IntPtr WindowFromPoint(Point point);
    [DllImport("user32.dll", EntryPoint = "GetWindowLongW")] private static extern int GetWindowLong(IntPtr hwnd, int index);

    [STAThread]
    private static int Main(string[] args)
    {
        try
        {
            Application.EnableVisualStyles();
            Application.SetCompatibleTextRenderingDefault(false);
            Application.SetUnhandledExceptionMode(UnhandledExceptionMode.ThrowException);
            string output = args.Length == 0 ? "proof" : args[0];
            Directory.CreateDirectory(output);
            Check(Environment.Is64BitProcess, "x64 process");
            Console.WriteLine(Environment.OSVersion + ", .NET Framework CLR " + Environment.Version);
            Behavior.Run();
            Artwork(output);
            Settings(output);
            Desktop();
            Console.WriteLine("PASS: Windows checks completed.");
            return 0;
        }
        catch (Exception error)
        {
            Console.Error.WriteLine(error);
            return 1;
        }
    }

    private static void Artwork(string output)
    {
        using var cat = new CatArt();
        using var sheet = new Bitmap(960, 672, PixelFormat.Format32bppPArgb);
        using var g = Graphics.FromImage(sheet);
        g.SmoothingMode = SmoothingMode.AntiAlias;
        g.PixelOffsetMode = PixelOffsetMode.Half;
        g.Clear(Color.FromArgb(244, 237, 222));
        var options = new Options { Pointer = PointerMark.Yarn };
        for (int i = 0; i < 6; i++)
        {
            double yaw = new[] { 0, -0.68, 1.56, 2.4, Math.PI, -1.56 }[i];
            int x = 8 + i * 160;
            var pose = new Pose { Time = 1.1, Paw = -1, Yaw = yaw };
            cat.Draw(g, new Rectangle(x, 4, 144, 144), options, pose);
            pose.Tap = 1;
            cat.Draw(g, new Rectangle(x, 148, 144, 144), options, pose);
            pose.Tap = 0;
            pose.Sit = 1;
            cat.Draw(g, new Rectangle(x, 292, 144, 144), options, pose);
            pose.Sit = 0;
            pose.Sleep = pose.Relax = 1;
            cat.Draw(g, new Rectangle(x + 9, 438, 126, 126), options, pose);
        }
        for (int i = 0; i < 7; i++)
        {
            options.Color = i;
            var ball = new YarnPose { Roll = 2 * i, Bearing = -0.25, Wave = 1 };
            var center = new Point(35 + i * 136, 620);
            PointerArt.Draw(g, center, 2.5, options, ball, true);
            PointerArt.Draw(g, center, 2.5, options, ball, false);
        }
        sheet.Save(Path.Combine(output, "poses.png"), ImageFormat.Png);
        using var sample = new Bitmap(128, 128, PixelFormat.Format32bppPArgb);
        using var canvas = Graphics.FromImage(sample);
        canvas.SmoothingMode = SmoothingMode.AntiAlias;
        for (int i = 0; i < 72; i++)
        {
            canvas.Clear(Color.Transparent);
            cat.Draw(canvas, new Rectangle(0, 0, 128, 128), options, new Pose { Yaw = i * Math.PI / 36, Time = 1 });
            Check(sample.GetPixel(64, 64).A == 255 && sample.GetPixel(0, 0).A == 0, "Cat and transparent background");
        }
        for (int mark = 0; mark < 4; mark++)
        for (int color = 0; color < 7; color++)
        {
            options.Pointer = (PointerMark)mark;
            options.Color = color;
            canvas.Clear(Color.Transparent);
            PointerArt.Draw(canvas, new Point(64, 64), 1.5, options, default, true);
            PointerArt.Draw(canvas, new Point(64, 64), 1.5, options, default, false);
            Check(sample.GetPixel(64, 64).A == (mark == 0 ? 0 : 255), "Click center");
        }
        Console.WriteLine("PASS: GDI+ motion sheet, transparent coat and 28 pointer/color combinations.");
    }

    private static void Pump(int milliseconds)
    {
        var watch = Stopwatch.StartNew();
        while (watch.ElapsedMilliseconds < milliseconds)
        {
            Application.DoEvents();
            Thread.Sleep(5);
        }
    }

    private static void Settings(string output)
    {
        var options = new Options { Pointer = PointerMark.Yarn, Color = 6, Eye = 3, Gap = 10, Size = 80 };
        using var icon = Icon.ExtractAssociatedIcon(typeof(Options).Assembly.Location);
        using var form = new SettingsForm(options, icon);
        form.Reveal();
        Pump(150);
        Console.WriteLine($"Settings: {form.Font.Name}, {form.DeviceDpi} DPI, {form.ClientSize}.");
        using var bitmap = new Bitmap(form.Width, form.Height);
        form.DrawToBitmap(bitmap, new Rectangle(Point.Empty, form.Size));
        bitmap.Save(Path.Combine(output, "settings.png"), ImageFormat.Png);
        foreach (Control c in form.Controls)
        {
            Check(form.ClientRectangle.Contains(c.Bounds), "Control outside form: " + c.Text);
            foreach (Control other in form.Controls)
                if (other != c) Check(!other.Bounds.IntersectsWith(c.Bounds), $"Overlapping controls: {c.Text} / {other.Text}");
        }
        var sound = form.Controls.OfType<CheckBox>().Single(c => c.Text == "効果音");
        sound.Checked = false;
        Check(!options.SoundEnabled && options.Volume == 30, "UI mute");
        sound.Checked = true;
        Check(options.SoundEnabled && options.Volume == 30, "UI unmute");
        form.Controls.OfType<Panel>().SelectMany(p => p.Controls.OfType<RadioButton>()).Single(c => c.Text == "点").Checked = true;
        Check(options.Pointer == PointerMark.Dot, "UI pointer");
        bool reset = false;
        form.Changed += o => reset = o.Pointer == PointerMark.Standard && o.Size == 66;
        form.Controls.OfType<Button>().Single(c => c.Text == "初期設定に戻す").PerformClick();
        Check(reset, "UI reset");
        form.Close();
        Check(!form.Visible && !form.IsDisposed, "Close to tray");
        form.Reveal();
        Check(form.Visible, "Reopen");
        Console.WriteLine("PASS: icon, settings layout, mouse controls, mute, reset, close and reopen.");
    }

    private static void Desktop()
    {
        var options = new Options { Muted = true };
        Rectangle? settings = null;
        using var overlay = new Overlay(options, () => settings);
        overlay.Warning += message => Console.WriteLine("Notice: " + message);
        overlay.Start();
        Pump(520);
        int style = GetWindowLong(overlay.Handle, -20);
        int expected = 0x80000 | 0x20 | 0x08000000 | 0x80;
        Check((style & expected) == expected, "Transparent no-activate window");
        Check(overlay.RawInput && overlay.Frames >= 3, "Mouse registration and layered animation");
        // UpdateLayeredWindow moves the native window independently of WinForms' cached bounds.
        Check(GetWindowRect(overlay.Handle, out var rect), "Read layered window rectangle");
        var drawn = Rectangle.FromLTRB(rect.Left, rect.Top, rect.Right, rect.Bottom);
        Console.WriteLine($"Native window {drawn}, form {overlay.Bounds}, desktop {SystemInformation.VirtualScreen}");
        Check(drawn.Width >= 36 && SystemInformation.VirtualScreen.IntersectsWith(drawn), "Visible overlay on desktop");
        Check(WindowFromPoint(new Point(drawn.Left + drawn.Width / 2, drawn.Top + drawn.Height / 2)) != overlay.Handle,
              "Click-through overlay");
        if (overlay.CaptureApplied)
        {
            Check(Native.GetWindowDisplayAffinity(overlay.Handle, out uint affinity) && affinity == 0x11, "Exclusion flag");
            Console.WriteLine("PASS: WDA_EXCLUDEFROMCAPTURE read back.");
        }
        else Console.WriteLine("SKIP: capture affinity unsupported in this session.");
        options.IncludeInScreenshots = true;
        overlay.Apply(options);
        if (overlay.CaptureApplied)
            Check(Native.GetWindowDisplayAffinity(overlay.Handle, out uint allowed) && allowed == 0, "Allow captures");
        settings = drawn;
        overlay.Apply(options);
        Check(!overlay.CatVisible, "Cat obscures settings");
        settings = null;
        overlay.Apply(options);
        Check(overlay.CatVisible, "Cat did not return after settings closed");
        Console.WriteLine("PASS: keep the cat clear of settings, then restore it.");
        overlay.Pause(true);
        int frames = overlay.Frames;
        Pump(180);
        Check(!overlay.Visible && overlay.Frames == frames, "Pause");
        overlay.Pause(false);
        Pump(180);
        Check(overlay.Visible && overlay.Frames > frames, "Resume");
        Console.WriteLine("PASS: raw mouse registration, layered rendering, click-through, pause and resume.");
    }
}
