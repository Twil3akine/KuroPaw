using System;
using System.Drawing;
using System.IO;
using System.Threading;
using System.Windows.Forms;
using Timer = System.Windows.Forms.Timer;

namespace KuroPaw;

internal static class Program
{
    [STAThread]
    private static int Main(string[] args)
    {
        if (args.Length == 1 && args[0] == "--cursor-guard") return CursorGuard.RunHelper();
        using var reopen = new EventWaitHandle(false, EventResetMode.AutoReset, @"Local\Twil3akine.KuroPaw.Open", out bool first);
        if (!first)
        {
            reopen.Set();
            return 0;
        }
        Application.EnableVisualStyles();
        Application.SetCompatibleTextRenderingDefault(false);
        Application.SetUnhandledExceptionMode(UnhandledExceptionMode.ThrowException);
        try
        {
            using var app = new TrayApp(reopen);
            Application.Run(app);
            return 0;
        }
        catch (Exception e)
        {
            MessageBox.Show("KuroPawを終了しました。\n" + e.Message, "KuroPaw", MessageBoxButtons.OK, MessageBoxIcon.Error);
            return 1;
        }
    }
}

internal sealed class TrayApp : ApplicationContext
{
    private readonly NotifyIcon tray = new();
    private readonly Icon icon = Icon.ExtractAssociatedIcon(Application.ExecutablePath);
    private readonly Overlay overlay;
    private readonly SettingsForm panel;
    private readonly Timer save = new() { Interval = 300 };
    private readonly Timer poll = new() { Interval = 300 };
    private Options options;
    private bool paused;
    private bool disposed;

    internal TrayApp(EventWaitHandle reopen)
    {
        bool firstLaunch = !File.Exists(Options.FilePath);
        options = Options.Load(Options.FilePath);
        panel = new SettingsForm(options, icon);
        overlay = new Overlay(options, () =>
            panel.Visible && panel.WindowState != FormWindowState.Minimized ? panel.Bounds : null);
        tray.Icon = icon;
        tray.Text = "KuroPaw";
        tray.MouseClick += (_, e) =>
        {
            if (e.Button == MouseButtons.Right) TogglePause();
            else if (e.Button == MouseButtons.Left) panel.Reveal();
        };
        tray.Visible = true;
        panel.Changed += value =>
        {
            options = value;
            overlay.Apply(value);
            save.Stop();
            save.Start();
        };
        panel.Preview += overlay.Preview;
        panel.TogglePause += TogglePause;
        panel.Quit += ExitThread;
        overlay.Warning += Warn;
        save.Tick += (_, _) => Save();
        poll.Tick += (_, _) => { if (reopen.WaitOne(0)) panel.Reveal(); };
        poll.Start();
        if (firstLaunch)
        {
            panel.Reveal();
            Save();
        }
        overlay.Start();
    }

    private void Warn(string message) =>
        tray.ShowBalloonTip(5000, "KuroPaw", message, ToolTipIcon.Warning);

    private void Save()
    {
        save.Stop();
        if (!options.Save(Options.FilePath)) Warn("設定を保存できませんでした。次回の起動時には前の設定に戻ります。");
    }

    private void TogglePause()
    {
        paused = !paused;
        overlay.Pause(paused);
        panel.SetPaused(paused);
        tray.Text = paused ? "KuroPaw（一時停止中）" : "KuroPaw";
    }

    protected override void Dispose(bool disposing)
    {
        if (disposing && !disposed)
        {
            disposed = true;
            overlay.Dispose();
            if (save.Enabled) Save();
            poll.Dispose();
            save.Dispose();
            tray.Visible = false;
            tray.Dispose();
            panel.Dispose();
            icon.Dispose();
        }
        base.Dispose(disposing);
    }
}
