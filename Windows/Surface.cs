using System;
using System.ComponentModel;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Imaging;
using System.Runtime.InteropServices;
using static KuroPaw.Native;

namespace KuroPaw;

// Draw into a reusable top-down premultiplied BGRA buffer. Only the rectangle
// enclosing the cat and pointer is submitted to the desktop compositor.
internal sealed class Surface : IDisposable
{
    private IntPtr dc, dib, previous;
    private Bitmap bitmap;
    private Graphics graphics;
    private readonly CatArt cat = new();

    private void EnsureSize(Size size)
    {
        if (bitmap != null && bitmap.Width >= size.Width && bitmap.Height >= size.Height) return;
        ReleaseBuffer();
        var info = new BitmapInfo
        {
            Size = Marshal.SizeOf<BitmapInfo>(), Width = (size.Width + 63) & ~63,
            Height = -((size.Height + 63) & ~63), Planes = 1, Bits = 32
        };
        dc = CreateCompatibleDC(IntPtr.Zero);
        if (dc == IntPtr.Zero) throw new Win32Exception();
        dib = CreateDIBSection(dc, ref info, 0, out var bits, IntPtr.Zero, 0);
        if (dib == IntPtr.Zero) throw new Win32Exception();
        previous = SelectObject(dc, dib);
        if (previous == IntPtr.Zero) throw new Win32Exception();
        bitmap = new Bitmap(info.Width, -info.Height, info.Width * 4, PixelFormat.Format32bppPArgb, bits);
        graphics = Graphics.FromImage(bitmap);
        graphics.SmoothingMode = SmoothingMode.AntiAlias;
        graphics.PixelOffsetMode = PixelOffsetMode.Half;
    }

    internal void Present(IntPtr window, Rectangle frame, Pose pose, Point point, YarnPose yarn, Options o, double scale, bool showCat)
    {
        var area = frame;
        if (o.Pointer != PointerMark.Standard)
        {
            int r = (int)Math.Ceiling(scale * (o.Pointer == PointerMark.Yarn ? 34 : 16));
            area = Rectangle.Union(frame, new Rectangle(point.X - r, point.Y - r, r * 2, r * 2));
        }
        EnsureSize(area.Size);
        frame.Offset(-area.X, -area.Y);
        point.Offset(-area.X, -area.Y);
        graphics.Clear(Color.Transparent);
        PointerArt.Draw(graphics, point, scale, o, yarn, true);
        if (showCat) cat.Draw(graphics, frame, o, pose);
        PointerArt.Draw(graphics, point, scale, o, yarn, false);
        graphics.Flush(FlushIntention.Sync);
        var position = area.Location;
        var size = area.Size;
        var origin = Point.Empty;
        var blend = new Native.Blend { Alpha = 255, Format = 1 };
        if (!UpdateLayeredWindow(window, IntPtr.Zero, ref position, ref size, dc, ref origin, 0, ref blend, 2))
            throw new Win32Exception();
    }

    private void ReleaseBuffer()
    {
        graphics?.Dispose();
        bitmap?.Dispose();
        graphics = null;
        bitmap = null;
        if (previous != IntPtr.Zero) SelectObject(dc, previous);
        if (dib != IntPtr.Zero) DeleteObject(dib);
        if (dc != IntPtr.Zero) DeleteDC(dc);
        previous = dib = dc = IntPtr.Zero;
    }

    public void Dispose()
    {
        cat.Dispose();
        ReleaseBuffer();
    }
}
