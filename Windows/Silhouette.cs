using System;
using System.Drawing;
using System.Drawing.Imaging;
using System.Runtime.InteropServices;
using static System.Math;
using static KuroPaw.Curves;

namespace KuroPaw;

// One continuous coat with a single outside border, as in Sources/Silhouette.swift.
internal sealed class Silhouette : IDisposable
{
    private readonly double[] distances;
    private readonly int[] pixels;
    private readonly Bitmap bitmap;
    private readonly double scale;
    internal int Side { get; }

    internal Silhouette(int side)
    {
        Side = side;
        scale = side / 128.0;
        distances = new double[side * side];
        pixels = new int[side * side];
        bitmap = new Bitmap(side, side, PixelFormat.Format32bppPArgb);
    }

    internal void Clear()
    {
        for (int i = 0; i < distances.Length; i++) distances[i] = 1000;
    }

    internal double Distance(PointF p)
    {
        int x = Min(Side - 1, Max(0, (int)(p.X * scale)));
        int y = Min(Side - 1, Max(0, (int)(p.Y * scale)));
        return distances[y * Side + x];
    }

    internal void Segment(PointF from, PointF to, double a, double b, double blend = 3)
    {
        double ax = from.X, ay = from.Y, bx = to.X, by = to.Y;
        double margin = Max(a, b) + 5 + blend;
        int x0 = Max(0, (int)((Min(ax, bx) - margin) * scale));
        int x1 = Min(Side, (int)((Max(ax, bx) + margin) * scale) + 1);
        int y0 = Max(0, (int)((Min(ay, by) - margin) * scale));
        int y1 = Min(Side, (int)((Max(ay, by) + margin) * scale) + 1);
        double length = Max(0.0001, Length(bx - ax, by - ay));
        double ux = (bx - ax) / length, uy = (by - ay) / length;
        double slope = Max(-1, Min(1, (a - b) / length));
        double sine = Sqrt(Max(0, 1 - slope * slope));
        bool circle = length <= Abs(a - b) + 0.001;
        double pitch = 1 / scale, factor = 0.25 / blend;
        for (int row = y0; row < y1; row++)
        {
            double y = (row + 0.5) * pitch, dy = y - ay;
            for (int col = x0; col < x1; col++)
            {
                double x = (col + 0.5) * pitch, dx = x - ax;
                double along = dx * ux + dy * uy, across = Abs(dx * uy - dy * ux);
                double plane = along * sine - across * slope;
                double d = (circle ? a >= b : plane <= 0)
                    ? Sqrt(dx * dx + dy * dy) - a
                    : (circle || plane >= length * sine)
                        ? Sqrt((x - bx) * (x - bx) + (y - by) * (y - by)) - b
                        : along * slope + across * sine - a;
                int i = row * Side + col;
                double old = distances[i], overlap = Max(0, blend - Abs(d - old));
                distances[i] = Min(d, old) - factor * overlap * overlap;
            }
        }
    }

    internal void Paint(Graphics g, Options coat)
    {
        double border = coat.Outline ? 3.35 : 0;
        for (int i = 0; i < distances.Length; i++)
        {
            double d = distances[i];
            double opacity = Min(1, 0.5 - (d - border) * scale);
            if (opacity <= 0) { pixels[i] = 0; continue; }
            double rim = coat.Outline ? Unit(0.5 + d * scale) : 0;
            double soft = coat.Shading ? 6 * Max(0, 1 + Min(d, 0) * 0.35) : 0;
            double value = (6 + soft) * (1 - rim);
            pixels[i] = (int)(255 * opacity) << 24 | (int)((value + 254 * rim) * opacity) << 16 |
                        (int)((value + 253 * rim) * opacity) << 8 | (int)((value + 3 + 242 * rim) * opacity);
        }
        var data = bitmap.LockBits(new Rectangle(0, 0, Side, Side), ImageLockMode.WriteOnly, bitmap.PixelFormat);
        try { Marshal.Copy(pixels, 0, data.Scan0, pixels.Length); }
        finally { bitmap.UnlockBits(data); }
        g.DrawImage(bitmap, new Rectangle(0, 0, 128, 128), 0, 0, Side, Side, GraphicsUnit.Pixel);
    }

    public void Dispose() => bitmap.Dispose();
}
