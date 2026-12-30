using System.Drawing;
using System.Drawing.Drawing2D;
using static System.Math;
using static KuroPaw.Ink;

namespace KuroPaw;

internal static class PointerArt
{
    internal static void Draw(Graphics g, Point point, double scale, Options o, YarnPose yarn, bool behind)
    {
        if (o.Pointer == PointerMark.Standard || (behind && o.Pointer != PointerMark.Yarn)) return;
        var save = g.Save();
        g.TranslateTransform(point.X, point.Y);
        g.ScaleTransform((float)scale, (float)scale);
        int tint = Options.Colors[o.Color];
        if (o.Pointer == PointerMark.Yarn)
        {
            int color = o.Color switch { 0 => 0xE1B851, 6 => 0x34313A, _ => tint };
            if (behind)
            {
                g.Shadow(4.4, 11.3, 13.7, 5.2, 0x251F2E, 0.26);
                Strand(g, color, yarn, true);
            }
            else Ball(g, color, yarn, o.Color == 6);
        }
        else
        {
            using var mark = new Shape();
            if (o.Pointer == PointerMark.Dot) mark.Oval(0, 0, 3.25, 3.25);
            else
            {
                mark.Move(0, -3.5).Curve(2.1, -3.5, 4.6, -0.4, 4.6, 1.6)
                    .Curve(4.6, 4.1, 2.3, 3.65, 0, 3.1).Curve(-2.3, 3.65, -4.6, 4.1, -4.6, 1.6)
                    .Curve(-4.6, -0.4, -2.1, -3.5, 0, -3.5);
                mark.Path.CloseFigure();
                for (int s = -1; s <= 1; s += 2)
                    mark.Oval(s * 2.3, -7.35, 1.45, 2).Oval(s * 6.35, -4.35, 1.35, 1.8);
            }
            g.Stroke(mark, 0xFFFFFF, 4);
            g.Stroke(mark, 0x191724, 2);
            g.Paint(mark, tint);
            using var dot = new Shape().Oval(0, 0, 1.2, 1.2);
            g.Paint(dot, o.Color == 6 ? 0xFFFFFF : 0x211F2A);
        }
        g.Restore(save);
    }

    private static void Strand(Graphics g, int color, YarnPose yarn, bool outlined)
    {
        double sag = Cos(yarn.Bearing), bend = 3.6 * Pow(Sin(yarn.Bearing), 5);
        using var path = new Shape().Move(3, 8.2 * sag + 0.4 * bend)
            .Curve(6.6, 13.3 * sag + bend, 13.2, 10.9 * sag + yarn.Wave + bend, 16, 5.3 * sag + yarn.Wave)
            .Curve(20.3, -2.2 * sag + yarn.Wave - 1.45 * bend,
                   24.6, 3.4 * sag - yarn.Wave + 0.6 * bend + 0.45 * yarn.Sway, 30, -yarn.Wave + yarn.Sway);
        var save = g.Save();
        g.Rotate(yarn.Bearing);
        if (outlined) g.Stroke(path, 0xFFFEF9, 4.2);
        if (color == 0xFFFDF8) g.Stroke(path, 0xB8AB9D, 2.2);
        g.Stroke(path, color, 1.6);
        g.Restore(save);
    }

    private static void Ball(Graphics g, int color, YarnPose yarn, bool black)
    {
        using var ball = new Shape().Oval(0, 0, 11, 11);
        g.Stroke(ball, 0xFFFEF9, 3.1);
        var save = g.Save();
        using var rim = new Shape().Oval(0, 0, 12.9, 12.9);
        g.SetClip(rim.Path, CombineMode.Intersect);
        Strand(g, color, yarn, false);
        g.Restore(save);
        g.Paint(ball, color);
        g.SetClip(ball.Path, CombineMode.Intersect);
        save = g.Save();
        g.Rotate(yarn.Roll);
        using var strands = new Shape()
            .Move(-6.7, -8.4).Quad(-4.4, -9.1, -1.7, -8.5)
            .Move(-9, -5.6).Quad(-6.2, -7.1, -2.7, -6.3)
            .Move(-10.5, -2.5).Quad(-8, -4.6, -3.8, -4.1)
            .Move(-10.7, 0.9).Quad(-8.9, -1.7, -5, -1.6)
            .Move(0, -11.1).Curve(-0.6, -7.6, -2.3, -3.8, -4, -1.25)
            .Move(2.85, -10.8).Curve(2.2, -7.1, 0.4, -2.9, -1.85, 0.35)
            .Move(5.45, -9.65).Curve(5.2, -6.5, 2.65, -1.25, 0.5, 1.9)
            .Move(7.9, -7.9).Quad(7.1, -3.35, 3.15, 3)
            .Move(9.85, -5.2).Quad(9.45, -1.4, 6, 3.7)
            .Move(10.95, -1).Quad(10.4, 1.5, 8.7, 3.7)
            .Move(-10.25, 4).Curve(-9.4, 0.7, -7.1, -1.6, -5, 0.4).Curve(-1.5, 4, 3.95, 6.6, 9.3, 5.15)
            .Move(-8.9, 6.6).Curve(-8.7, 3.95, -7.45, 1.75, -6, 3.2).Curve(-3.25, 6.4, 1.45, 8.55, 7.15, 7.95)
            .Move(-7.1, 8.45).Curve(-7.1, 6.5, -6.77, 6, -5.75, 7.02).Quad(-2.4, 10, 2.85, 10.35);
        g.Stroke(strands, black ? 0x040307 : 0x461A02, 0.91, black ? 0.8 : 0.37);
        g.TranslateTransform(0.39f, 0.5f);
        g.Stroke(strands, 0xFFFFEC, 0.45, black ? 0.28 : 0.18);
        g.Restore(save);
        using var light = new PathGradientBrush(ball.Path)
        {
            CenterPoint = PointAt(-3, -4.8),
            InterpolationColors = new ColorBlend
            {
                Positions = new[] { 0f, 0.35f, 1f },
                Colors = new[] { Rgb(0x321708, black ? 0.46 : 0.18), Rgb(0xffffff, 0), Rgb(0xFFFAE5, black ? 0.10 : 0.14) }
            }
        };
        g.FillPath(light, ball.Path);
    }
}
