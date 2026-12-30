using System;
using System.Diagnostics;
using System.Drawing;
using System.Runtime.InteropServices;
using System.Windows.Forms;
using static KuroPaw.Native;

namespace KuroPaw;

internal sealed class Overlay : Form
{
    private readonly Stopwatch clock = Stopwatch.StartNew();
    private readonly Timer timer = new() { Interval = 16 };
    private readonly Effects effects = new();
    private readonly Surface surface = new();
    private readonly CursorGuard cursorGuard = new();
    private readonly Func<Rectangle?> settingsBounds;
    private Motion motion = new(0);
    private YarnMotion yarn = new();
    private Options options;
    private Rectangle screen;
    private double scale = 1;
    private bool paused;
    private bool ready;
    private bool disposed;
    private bool? capture;
    internal bool RawInput { get; private set; }
    internal bool CaptureApplied { get; private set; }
    internal bool CatVisible { get; private set; }
    internal int Frames { get; private set; }
    internal event Action<string> Warning;
    private double Now => clock.Elapsed.TotalSeconds;

    internal Overlay(Options options, Func<Rectangle?> settingsBounds)
    {
        this.options = options;
        this.settingsBounds = settingsBounds;
        FormBorderStyle = FormBorderStyle.None;
        StartPosition = FormStartPosition.Manual;
        Location = new Point(-16000, -16000);
        ClientSize = new Size(1, 1);
        ShowInTaskbar = false;
        TopMost = true;
        AutoScaleMode = AutoScaleMode.None;
        timer.Tick += (_, _) => Render();
        cursorGuard.Unavailable += () => Warning?.Invoke("Windowsのカーソルを隠せませんでした。「標準」に戻すと重なりを解消できます。");
    }

    protected override bool ShowWithoutActivation => true;

    protected override CreateParams CreateParams
    {
        get
        {
            var cp = base.CreateParams;
            // Layered, click-through, no activation, hidden from Alt+Tab.
            cp.ExStyle |= 0x80000 | 0x20 | 0x08000000 | 0x80;
            return cp;
        }
    }

    protected override void OnHandleCreated(EventArgs e)
    {
        base.OnHandleCreated(e);
        var mouse = new InputDevice { Page = 1, Usage = 2, Flags = 0x100, Window = Handle };
        RawInput = RegisterRawInputDevices(ref mouse, 1, (uint)Marshal.SizeOf<InputDevice>());
        capture = null;
        screen = Rectangle.Empty;
    }

    protected override void OnHandleDestroyed(EventArgs e)
    {
        cursorGuard?.Dispose();
        base.OnHandleDestroyed(e);
    }

    internal void Start()
    {
        Show();
        ready = true;
        if (!RawInput) Warning?.Invoke("マウスのホイール操作を取得できませんでした。クリックと移動には反応します。");
        Render();
        timer.Start();
    }

    internal void Apply(Options value)
    {
        options = value;
        if (!value.SoundEnabled) effects.Stop();
        if (value.Pointer != PointerMark.Yarn || value.Quiet) yarn = new YarnMotion();
        if (!paused) Render();
    }

    internal void Preview() { if (!paused) effects.Preview(options.PlaybackVolume); }

    internal void Pause(bool value)
    {
        if (paused == value) return;
        paused = value;
        if (paused)
        {
            timer.Stop();
            cursorGuard.Update(false, Now);
            effects.Stop();
            Hide();
        }
        else
        {
            motion = new Motion(Now);
            yarn = new YarnMotion();
            Show();
            Render();
            timer.Start();
        }
    }

    private void Render()
    {
        if (disposed || !ready || paused) return;
        double now = Now;
        if (!GetCursorPos(out var point) || !IsWindowVisible(Handle) ||
            (DwmGetWindowAttribute(Handle, 14, out var cloaked, 4) == 0 && cloaked != 0))
        {
            cursorGuard.Update(false, now);
            timer.Interval = 100;
            return;
        }
        if (!screen.Contains(point))
        {
            screen = Screen.FromPoint(point).Bounds;
            var monitor = MonitorFromPoint(point, 2);
            scale = GetDpiForMonitor(monitor, 0, out uint dpi, out _) == 0 ? Math.Max(1, dpi / 96.0) : 1;
        }
        if (capture != options.IncludeInScreenshots)
        {
            capture = options.IncludeInScreenshots;
            CaptureApplied = SetWindowDisplayAffinity(Handle, capture.Value ? 0u : 0x11u);
            if (!CaptureApplied && !capture.Value) Warning?.Invoke("この環境ではスクリーンショットに猫が写ることがあります。撮影前に一時停止してください。");
        }
        if (!RawInput)
        {
            var buttons = MouseButtons;
            int mask = ((buttons & MouseButtons.Left) != 0 ? 1 : 0) | ((buttons & MouseButtons.Right) != 0 ? 2 : 0)
                | ((buttons & MouseButtons.Middle) != 0 ? 4 : 0);
            HandleButtons(mask, now, point);
        }
        var sample = motion.Sample(now, point, screen, options, scale);
        var ball = options.Pointer == PointerMark.Yarn && !options.Quiet ? yarn.Sample(now, point, scale) : default;
        var panel = settingsBounds();
        CatVisible = !panel.HasValue || (!panel.Value.Contains(point) && !panel.Value.IntersectsWith(sample.Frame));
        surface.Present(Handle, sample.Frame, sample.Pose, point, ball, options, scale, CatVisible);
        Frames++;
        if (Frames % 60 == 1) SetWindowPos(Handle, new IntPtr(-1), 0, 0, 0, 0, 0x13);
        cursorGuard.Update(options.Pointer != PointerMark.Standard, now);
        if (CatVisible) effects.Play(sample.Sound, now, options.PlaybackVolume);
        timer.Interval = motion.Interval(now);
    }

    private void HandleButtons(int mask, double now, Point point)
    {
        if (mask == motion.Pressed) return;
        var cue = motion.Buttons(mask, now);
        if (settingsBounds()?.Contains(point) != true) effects.Play(cue, now, options.PlaybackVolume);
    }

    protected override void WndProc(ref Message message)
    {
        if (message.Msg == 0x84) // WM_NCHITTEST
        {
            message.Result = new IntPtr(-1);
            return;
        }
        if (message.Msg == 0x7e || message.Msg == 0x2e0) screen = Rectangle.Empty;
        if (message.Msg == 0xff && ready && !paused && !disposed)
        {
            uint size = 48;
            if (GetRawInputData(message.LParam, 0x10000003, out var mouse, ref size, 24) == 48 && mouse.Type == 0)
            {
                if (timer.Interval != 16) timer.Interval = 16;
                if (mouse.Buttons != 0 && GetCursorPos(out var point))
                {
                    double now = Now;
                    for (int i = 0; i < 3; i++)
                    {
                        if ((mouse.Buttons & (1 << (2 * i))) != 0) HandleButtons(motion.Pressed | (1 << i), now, point);
                        if ((mouse.Buttons & (2 << (2 * i))) != 0) HandleButtons(motion.Pressed & ~(1 << i), now, point);
                    }
                    if ((mouse.Buttons & 0xc00) != 0 && settingsBounds()?.Contains(point) != true) motion.Scroll(mouse.Wheel, now);
                }
            }
        }
        base.WndProc(ref message);
    }

    protected override void Dispose(bool disposing)
    {
        if (disposing && !disposed)
        {
            disposed = true;
            timer.Dispose();
            cursorGuard.Dispose();
            effects.Dispose();
            surface.Dispose();
        }
        base.Dispose(disposing);
    }
}
