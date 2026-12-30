using System;
using System.ComponentModel;
using System.Diagnostics;
using System.IO;
using System.Runtime.InteropServices;
using System.Windows.Forms;

namespace KuroPaw;

// The helper owns the temporary cursor visibility change. No cursor themes or
// registry entries are replaced. EOF or a stalled renderer restores the arrow.
internal sealed class CursorGuard : IDisposable
{
    private Process helper;
    private double nextPulse;
    private bool unavailable;
    internal event Action Unavailable;

    [DllImport("Magnification.dll")] private static extern bool MagInitialize();
    [DllImport("Magnification.dll")] private static extern bool MagShowSystemCursor(bool show);
    [DllImport("Magnification.dll")] private static extern bool MagUninitialize();

    internal static int RunHelper()
    {
        if (!Console.IsInputRedirected) return 1;
        using var input = Console.OpenStandardInput();
        if (!MagInitialize()) return 1;
        bool hidden = false;
        int status = 0;
        try
        {
            var signal = new byte[1];
            while (true)
            {
                var read = input.ReadAsync(signal, 0, 1);
                if (!read.Wait(1800) || read.Result != 1 || signal[0] != 1) break;
                if (!hidden)
                {
                    if (!MagShowSystemCursor(false)) { status = 1; break; }
                    hidden = true;
                }
            }
        }
        catch (Exception e) when (e is IOException or AggregateException) { status = 1; }
        finally
        {
            if (hidden && !MagShowSystemCursor(true)) status = 1;
            MagUninitialize();
        }
        return status;
    }

    internal void Update(bool custom, double now)
    {
        if (!custom)
        {
            Dispose();
            unavailable = false;
            return;
        }
        if (unavailable || now < nextPulse) return;
        nextPulse = now + 0.25;
        try
        {
            if (helper != null && helper.HasExited)
            {
                int exit = helper.ExitCode;
                Dispose();
                if (exit != 0) throw new IOException();
            }
            helper ??= Process.Start(new ProcessStartInfo(Application.ExecutablePath, "--cursor-guard")
            {
                UseShellExecute = false, CreateNoWindow = true, RedirectStandardInput = true
            });
            helper.StandardInput.BaseStream.WriteByte(1);
            helper.StandardInput.BaseStream.Flush();
        }
        catch (Exception e) when (e is IOException or InvalidOperationException or Win32Exception)
        {
            Dispose();
            unavailable = true;
            Unavailable?.Invoke();
        }
    }

    public void Dispose()
    {
        nextPulse = 0;
        if (helper == null) return;
        try { helper.StandardInput.Close(); }
        catch (IOException) { }
        if ((!helper.WaitForExit(400) || helper.ExitCode != 0) && MagInitialize())
        {
            MagShowSystemCursor(true);
            MagUninitialize();
        }
        helper.Dispose();
        helper = null;
    }
}
