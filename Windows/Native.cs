using System;
using System.Drawing;
using System.Runtime.InteropServices;

[assembly: DefaultDllImportSearchPaths(DllImportSearchPath.System32)]

namespace KuroPaw;

internal static class Native
{
    [StructLayout(LayoutKind.Sequential)]
    internal struct Blend
    {
        public byte Operation, Flags, Alpha, Format;
    }

    [StructLayout(LayoutKind.Sequential)]
    internal struct BitmapInfo
    {
        public int Size, Width, Height;
        public ushort Planes, Bits;
        public uint Compression, ByteSize;
        public int XResolution, YResolution;
        public uint Used, Important;
    }

    [StructLayout(LayoutKind.Sequential)]
    internal struct InputDevice
    {
        public ushort Page, Usage;
        public uint Flags;
        public IntPtr Window;
    }

    // x64 RAWINPUTHEADER (24 bytes) followed by RAWMOUSE.
    [StructLayout(LayoutKind.Explicit, Size = 48)]
    internal struct MouseInput
    {
        [FieldOffset(0)] public uint Type;
        [FieldOffset(28)] public ushort Buttons;
        [FieldOffset(30)] public short Wheel;
    }

    [DllImport("user32.dll", SetLastError = true)]
    internal static extern bool RegisterRawInputDevices(ref InputDevice device, uint count, uint size);
    [DllImport("user32.dll")]
    internal static extern uint GetRawInputData(IntPtr raw, uint command, out MouseInput data, ref uint size, uint headerSize);
    [DllImport("user32.dll")]
    internal static extern bool GetCursorPos(out Point point);
    [DllImport("user32.dll")]
    internal static extern IntPtr MonitorFromPoint(Point point, uint flags);
    [DllImport("shcore.dll")]
    internal static extern int GetDpiForMonitor(IntPtr monitor, int type, out uint x, out uint y);
    [DllImport("user32.dll", SetLastError = true)]
    internal static extern bool SetWindowDisplayAffinity(IntPtr window, uint affinity);
    [DllImport("user32.dll")]
    internal static extern bool GetWindowDisplayAffinity(IntPtr window, out uint affinity);
    [DllImport("user32.dll")]
    internal static extern bool SetWindowPos(IntPtr window, IntPtr after, int x, int y, int width, int height, uint flags);
    [DllImport("user32.dll")]
    internal static extern bool IsWindowVisible(IntPtr window);
    [DllImport("dwmapi.dll")]
    internal static extern int DwmGetWindowAttribute(IntPtr window, uint attribute, out int value, int size);
    [DllImport("gdi32.dll", SetLastError = true)]
    internal static extern IntPtr CreateCompatibleDC(IntPtr dc);
    [DllImport("gdi32.dll", SetLastError = true)]
    internal static extern IntPtr CreateDIBSection(IntPtr dc, ref BitmapInfo info, uint usage, out IntPtr bits, IntPtr section, uint offset);
    [DllImport("gdi32.dll")]
    internal static extern IntPtr SelectObject(IntPtr dc, IntPtr obj);
    [DllImport("gdi32.dll")]
    internal static extern bool DeleteObject(IntPtr obj);
    [DllImport("gdi32.dll")]
    internal static extern bool DeleteDC(IntPtr dc);
    [DllImport("user32.dll", SetLastError = true)]
    internal static extern bool UpdateLayeredWindow(IntPtr window, IntPtr target, ref Point position, ref Size size, IntPtr dc,
        ref Point origin, uint key, ref Blend blend, uint flags);
}
