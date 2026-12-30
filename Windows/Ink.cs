using System;
using System.Drawing;
using System.Drawing.Drawing2D;
using static System.Math;
using static KuroPaw.Ink;

namespace KuroPaw;

internal static class Ink
{
    internal static PointF PointAt(double x, double y) => new((float)x, (float)y);
    internal static Color Rgb(int hex, double alpha = 1) =>
        Color.FromArgb((int)Round(255 * Curves.Unit(alpha)), hex >> 16, (hex >> 8) & 255, hex & 255);

    internal static void Rotate(this Graphics g, double radians) => g.RotateTransform((float)(180 * radians / PI));

    internal static void Stroke(this Graphics g, Shape path, int color, double width, double alpha = 1)
    {
        using var pen = new Pen(Rgb(color, alpha), (float)width)
        {
            StartCap = LineCap.Round, EndCap = LineCap.Round, LineJoin = LineJoin.Round
        };
        g.DrawPath(pen, path.Path);
    }

    internal static void Paint(this Graphics g, Shape path, int color, double alpha = 1)
    {
        using var brush = new SolidBrush(Rgb(color, alpha));
        g.FillPath(brush, path.Path);
    }

    internal static void Shadow(this Graphics g, double x, double y, double rx, double ry, int color, double alpha)
    {
        using var oval = new Shape().Oval(x, y, rx, ry);
        using var brush = new PathGradientBrush(oval.Path)
        {
            CenterColor = Rgb(color, alpha), SurroundColors = new[] { Rgb(color, 0) }
        };
        g.FillPath(brush, oval.Path);
    }
}

internal sealed class Shape : IDisposable
{
    internal readonly GraphicsPath Path = new(FillMode.Winding);
    private PointF point;

    internal Shape Move(double x, double y) => Move(PointAt(x, y));
    internal Shape Move(PointF p)
    {
        Path.StartFigure();
        point = p;
        return this;
    }

    internal Shape Line(double x, double y)
    {
        var p = PointAt(x, y);
        Path.AddLine(point, p);
        point = p;
        return this;
    }

    internal Shape Oval(double x, double y, double rx, double ry)
    {
        Path.AddEllipse((float)(x - rx), (float)(y - ry), (float)(2 * rx), (float)(2 * ry));
        return this;
    }

    internal Shape Curve(double x1, double y1, double x2, double y2, double x, double y) =>
        Curve(PointAt(x1, y1), PointAt(x2, y2), PointAt(x, y));

    internal Shape Curve(PointF a, PointF b, PointF p)
    {
        Path.AddBezier(point, a, b, p);
        point = p;
        return this;
    }

    internal Shape Quad(double x1, double y1, double x, double y) => Quad(PointAt(x1, y1), PointAt(x, y));

    internal Shape Quad(PointF a, PointF p) =>
        Curve(PointAt((point.X + 2 * a.X) / 3, (point.Y + 2 * a.Y) / 3),
              PointAt((p.X + 2 * a.X) / 3, (p.Y + 2 * a.Y) / 3), p);

    public void Dispose() => Path.Dispose();
}
