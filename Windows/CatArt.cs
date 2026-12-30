using System;
using System.Drawing;
using System.Drawing.Drawing2D;
using static System.Math;
using static KuroPaw.Curves;
using static KuroPaw.Ink;

namespace KuroPaw;

// Keep the geometry in step with Sources/CatArt.swift. X is forward, Y up, Z sideways.
internal sealed class CatArt : IDisposable
{
    private struct V(double x, double y, double z)
    {
        internal double X = x, Y = y, Z = z;
        public static V operator +(V a, V b) => new(a.X + b.X, a.Y + b.Y, a.Z + b.Z);
        public static V operator *(V a, double b) => new(a.X * b, a.Y * b, a.Z * b);
    }

    private static V Mix(V a, V b, double t) => a * (1 - t) + b * t;

    private Silhouette fur;
    private Graphics g;
    private Options coat;
    private Pose pose;
    private double t, breath, rest, bound, bob, low, spin, pivot, floor, yaw, headYaw;
    private V center;

    internal void Draw(Graphics canvas, Rectangle box, Options options, Pose state)
    {
        g = canvas;
        pose = state;
        coat = options;
        t = pose.Time;
        breath = pose.Quiet ? 0 : Sin(2.7 * t);
        rest = Max(pose.Sleep, pose.Relax);
        bound = pose.Walk * (1 - Cos(2 * pose.Stride)) / 2;
        bob = 5.7 * bound + 3.2 * pose.Surprise + 2 * pose.Tap;
        low = Max(rest, pose.Hold * 0.63);
        spin = pose.Tuck > 0 ? pose.Roll : 0;
        pivot = 33 * pose.Tuck;
        floor = 105 - 2 * bound + 6 * rest - 9 * pose.Tuck - 6 * Sin(pose.Dizzy * PI);
        yaw = pose.Yaw;
        headYaw = yaw - (0.20 + 0.29 * rest) * Sin(yaw) * (1 - pose.Walk);
        double y = 51 + bob + 1.1 * breath - 11 * low - 18 * pose.Sleep - 4 * pose.Walk;
        var standing = new V(18 + 4 * low + 4 * pose.Walk, y, 0);
        var sitting = Mix(standing, new V(11, 54.5 + breath, 0), pose.Sit);
        var rolling = Mix(sitting, new V(9, 37, 0), pose.Tuck);
        center = Mix(rolling, new V(19, 23, 0), pose.Dizzy);

        int size = Max(60, box.Width);
        if (fur?.Side != size)
        {
            fur?.Dispose();
            fur = new Silhouette(size);
        }
        fur.Clear();
        var save = g.Save();
        g.TranslateTransform(box.X, box.Y);
        g.ScaleTransform(box.Width / 128f, box.Height / 128f);
        if (coat.Shading) g.Shadow(65, 108 + rest * 6, 44 - 10 * pose.Tuck, 10, 0x070712, 0.23 - 0.11 * bound);
        Tail();
        Trunk();
        Legs();
        Head();
        fur.Paint(g, coat);
        ForelegShade();
        Face();
        Accents();
        g.Restore(save);
    }

    private PointF Project(V p)
    {
        double f = p.X * Cos(spin) + (p.Y - pivot) * Sin(spin);
        double height = (p.Y - pivot) * Cos(spin) - p.X * Sin(spin) + pivot + 7 * pose.Tuck;
        double flip = (yaw > 0 ? -1 : 1) * PI * pose.Dizzy;
        double y = (height - 25) * Cos(flip) + p.Z * Sin(flip) + 25;
        double side = p.Z * Cos(flip) - (height - 25) * Sin(flip);
        double x = f * Sin(yaw) + side * Cos(yaw);
        double z = f * Cos(yaw) - side * Sin(yaw);
        double scale = 1 - 0.16 * Sin(pose.Dizzy * PI) - 0.22 * Abs(Cos(yaw)) * pose.Dizzy;
        return PointAt(64 + x * scale, 64 + (floor - 64 - y * 0.943 + z * 0.332) * scale);
    }

    private PointF OnHead(double f, double h, double s)
    {
        double tilt = (pose.Quiet ? 0 : 0.09 * Sin(t * 1.6)) + pose.Paw * pose.Tap * 0.19
            - 0.20 * pose.Sleep * Sin(yaw) + 0.07 * pose.Walk * Sin(pose.Stride);
        double pitch = 0.15 - 0.19 * rest - 0.035 * pose.Sleep - 0.18 * pose.Hold
            + pose.Tap * 0.1 - 1.22 * pose.Dizzy;
        double angle = (headYaw - yaw) * (1 - pose.Dizzy) + Sin(yaw) * 0.61 * pose.Dizzy;
        double side = s * Cos(tilt) - h * Sin(tilt), up = s * Sin(tilt) + h * Cos(tilt);
        double forward = f * Cos(pitch) - up * Sin(pitch), height = up * Cos(pitch) + f * Sin(pitch);
        var v = new V(forward * Cos(angle) - side * Sin(angle), height, side * Cos(angle) + forward * Sin(angle));
        return Project(center + v * (1 - 0.09 * pose.Tuck - 0.06 * pose.Dizzy));
    }

    private void Trunk()
    {
        double h = 29 + bob - 13 * low + 0.75 * breath;
        var hips = new V(-16 - 4 * pose.Walk + 4 * pose.Sit, h - 10.3 * pose.Sit + 6 * pose.Dizzy, 0);
        var shoulders = new V(13 - 5 * pose.Sit, h - 6 * pose.Hold + 5 * pose.Sit, 0);
        var hip = Mix(hips, new V(-8, 30, 0), pose.Tuck);
        var chest = Mix(shoulders, new V(6, 28, 0), pose.Tuck);
        fur.Segment(Project(hip), Project(chest), 18 + pose.Sit, 18.8 - 1.8 * pose.Sit, 7);
        fur.Segment(Project(chest), Project(center), 16, 16, 6);
    }

    private void Head()
    {
        double r = 22.2 - 1.8 * pose.Tuck;
        fur.Segment(OnHead(0, 0, -2.5), OnHead(0, 0, 2.5), r, r);
        for (int s = -1; s <= 1; s += 2)
        {
            double flick = pose.Quiet ? 0 : Pow(Max(0, Cos(t * 1.4 + s)), 48);
            var start = OnHead(-0.7, 10, s * 12);
            var tip = OnHead(-2, 39 - 4 * flick - 2 * s - 5 * pose.Tuck, s * (16.2 + 3 * flick));
            fur.Segment(start, tip, 11.5, 1.88, 5.1);
        }
    }

    private void Legs()
    {
        for (int pair = 0; pair <= 1; pair++)
        for (int side = -1; side <= 1; side += 2)
        {
            bool front = pair == 0;
            double phase = pose.Stride + (front ? 0 : PI) + (side > 0 ? PI : 0);
            double step = 10.4 * Sin(phase) * pose.Walk;
            double up = 10 * Max(0, Cos(phase)) * pose.Walk;
            double rootX = (front ? 14 : -17) + (front ? 1 : -1) * pose.Walk * 3;
            double rootY = 25 + bob - low * 10 - (front ? pose.Hold * 6 : 0);
            var standing = new V(rootX, rootY, side * 9.5);
            var root = Mix(standing, new V(front ? 13 : -11, front ? 31 : 19, side * 8.5), pose.Sit);
            double height = 7 + up + pose.Surprise * 6 + bound * 1.5;
            var foot = new V(rootX + step + (front ? 2.5 : -2.5), height, side * 10.5);
            foot = Mix(foot, new V(front ? 22 : 1, 6.5, side * 9), rest);
            foot = Mix(foot, new V(front ? 15 : 5, 6.8, side * 8.5), pose.Sit);
            if (front) foot = Mix(foot, new V(47, 5.7, side * 6.5), pose.Hold);
            foot = Mix(foot, new V(front ? 5 : -6, 17, side * 8), pose.Tuck);
            double kick = 2.6 * Sin(t * 18 + phase);
            foot = Mix(foot, new V(front ? 13 : -19, -2 + kick, side * 6), pose.Dizzy);
            bool striking = front && (pose.Paw == side || pose.Paw == 0);
            double hit = striking ? pose.Tap * (1 - pose.Hold) : 0;
            if (hit > 0)
            {
                foot = Mix(foot, new V(45.5, 10, side * 9.5), hit);
                foot.Y += 34 * hit * (1 - hit);
            }
            var start = Project(root);
            var tip = Project(foot);
            if (hit > 0.72 && !pose.Quiet)
            {
                double visible = Smooth(fur.Distance(tip) / 6);
                if (visible > 0) Impact(tip, Smooth((hit - 0.72) / 0.28) * visible);
            }
            double fold = front ? 0 : pose.Sit + rest;
            double bend = (front ? -2 : 3.2) * pose.Walk + 3.2 * fold;
            var knee = PointAt(start.X + 0.52 * (tip.X - start.X) + bend * Sin(yaw),
                               start.Y + 0.52 * (tip.Y - start.Y) + bend * Cos(yaw) * 0.332);
            fur.Segment(start, knee, 9.3, 7.9 + 3.1 * fold, 5.6);
            fur.Segment(knee, tip, 7.6 + 3.1 * fold, 7.4, 2.2);
        }
    }

    // Paint behind the coat to keep a swat away from the viewer occluded.
    private void Impact(PointF tip, double intensity)
    {
        var save = g.Save();
        g.TranslateTransform(tip.X, tip.Y);
        g.Rotate(Atan2(0.332 * Cos(yaw), Sin(yaw)) - 0.47);
        using var dash = new Shape().Move(10, 0).Line(10 + 3.4 * intensity, 0);
        for (int i = 0; i < 3; i++)
        {
            g.Stroke(dash, 0xFFFEF8, 3.8, intensity);
            g.Stroke(dash, 0x111018, 1.9, intensity);
            g.Rotate(0.47);
        }
        g.Restore(save);
    }

    private void Tail()
    {
        double wave = pose.Quiet ? 0 : Sin(2.65 * t);
        double h = 29 - 12 * low + bob;
        var a = Mix(new V(-26, h, 0), new V(-22, 9 - 7.7 * Cos(yaw), 0), pose.Sit);
        double sweep = -29 * Exp(-6 * Pow(Sin(yaw), 2)) * Tanh(9 * Sin(yaw));
        var b = new V(-45 - 7 * pose.Walk, h + 8, sweep + wave * 4);
        var d = new V(-40 - 11 * pose.Walk + 5 * wave, 85 + 2 * wave - pose.Walk * 23, sweep + wave * 8);
        var control = new V(-47 - pose.Walk * 9, 73 - pose.Walk * 22, sweep + 5);
        double side = yaw > 0 ? -1 : 1;
        var previous = Project(a);
        for (int i = 1; i <= 12; i++)
        {
            double u = i / 12.0, v = 1 - u;
            var tip = a * (v * v * v) + b * (3 * u * v * v) + control * (3 * u * u * v) + d * (u * u * u);
            var curl = new V(-32 * Cos(u * 2.85), 16 - 10 * u + wave * 1.5 * u, side * 21 * Sin(u * 2.32));
            double spread = (Cos(yaw) >= 0 ? side : -side) * (16 + 24 * Abs(Cos(yaw)));
            var ground = new V(-22 - 25 * u, 9 - 10 * Sin(1.63 * u) + 2.5 * u * wave, spread * u);
            ground.Y += (ground.X * Cos(yaw) - ground.Z * Sin(yaw)) * 0.35;
            tip = tip * Max(0, 1 - pose.Sit - rest) + ground * pose.Sit + curl * rest;
            tip = Mix(tip, new V(-23 - 34 * u, 39 + 14 * Sin(2 * u) + wave * u * 5, 4), pose.Dizzy);
            tip = Mix(tip, new V(-17 * Cos(u * 3), 26 - 9 * Sin(u * 3), side * 14), pose.Tuck);
            var next = Project(tip);
            double width = 5.9 - 3.7 * u;
            fur.Segment(previous, next, width + 0.31, width, 0.08);
            previous = next;
        }
    }

    private void ForelegShade()
    {
        if (!coat.Shading || pose.Sit <= 0 || Cos(yaw) <= -0.36) return;
        double side = Sin(yaw) > 0 ? -1 : 1;
        var shoulder = Project(new V(6, 24, 12 * side));
        using var arm = new Shape().Move(shoulder)
            .Curve(Project(new V(8, 16, 12 * side)), Project(new V(5, 8, 11 * side)), Project(new V(8, 3, 10 * side)))
            .Quad(Project(new V(8, 13, 12 * side)), shoulder);
        g.Paint(arm, 0x46444A, 0.94 * pose.Sit);
    }

    private void Face()
    {
        var head = Project(center);
        if (coat.Shading && Cos(headYaw) > 0.04 && pose.Tuck < 0.15 && pose.Dizzy < 0.12)
        {
            var save = g.Save();
            g.TranslateTransform(head.X, head.Y);
            if (yaw > 0) g.ScaleTransform(-1, 1);
            using var chin = new Shape().Move(21.5, -7)
                .Curve(28, 7, 15, 23, -2, 21.3).Curve(14, 21, 26, 8, 21.5, -7);
            g.Paint(chin, 0x48484E, 0.82);
            g.Restore(save);
        }
        double blink = Smooth(1 - Abs(t % 4.9 - 2.27) / 0.115);
        double close = Max(blink, Max(pose.Sleep, pose.Surprise));
        for (int s = -1; s <= 1; s += 2)
        {
            double theta = s * 0.48;
            double x = 18.6 * Cos(theta), z = 18.6 * Sin(theta);
            var p = OnHead(x, -2.8, z);
            var right = OnHead(x - Sin(theta), -2.8, z + Cos(theta));
            var lower = OnHead(x, -3.8, z);
            float a = right.X - p.X, b = right.Y - p.Y, c = lower.X - p.X, d = lower.Y - p.Y;
            if (a * d - b * c <= 0.13) continue;
            var save = g.Save();
            using var basis = new Matrix(a, b, c, d, p.X, p.Y);
            g.MultiplyTransform(basis);
            g.ScaleTransform(1.08f, (float)(1 - 0.12 * rest));
            double radius = 4.85 + 0.5 * pose.Tap;
            using var eye = new Shape();
            int color = Options.Eyes[coat.Eye];
            if (pose.Dazed > 0.35)
            {
                eye.Move(0, 0);
                for (int i = 1; i <= 36; i++)
                {
                    double angle = i * 0.35 - t * 7, r = radius * i / 36;
                    eye.Line(r * Cos(angle), r * Sin(angle));
                }
                g.Stroke(eye, color, 1.5);
            }
            else if (close > 0.65)
            {
                eye.Move(-radius, 0).Quad(0, pose.Surprise > 0.35 ? -4.1 : 4.2, radius, 0);
                g.Stroke(eye, color, 1.7);
            }
            else
            {
                eye.Oval(0, 0, radius, radius * (1 - close * 0.95 - 0.2 * rest));
                g.Stroke(eye, color, 1.84);
            }
            g.Restore(save);
        }
    }

    private void Accents()
    {
        if (pose.Dizzy > 0.35)
        {
            var p = Project(center);
            using var star = new Shape().Move(0, -1).Quad(0.15, -0.12, 1, 0).Quad(0.15, 0.12, 0, 1)
                .Quad(-0.15, 0.12, -1, 0).Quad(-0.15, -0.12, 0, -1);
            for (int i = 0; i < 5; i++)
            {
                double phase = i * 2 * PI / 5 + t * 5;
                var save = g.Save();
                g.TranslateTransform(p.X + (float)(19 * Cos(phase)), p.Y - 30 + (float)(7 * Sin(phase)));
                float r = (float)(pose.Dizzy * (4 + Sin(phase)));
                g.ScaleTransform(r * 0.81f, r);
                g.Paint(star, 0xFBC451);
                g.Restore(save);
            }
        }
        if (pose.Surprise > 0.25)
        {
            for (int side = -1; side <= 1; side += 2)
            for (int line = 0; line < 2; line++)
            {
                double x = 64 + (43 + 5.5 * line) * side;
                using var arc = new Shape().Move(x, 63).Quad(x + 4 * side, 74, x, 85);
                g.Stroke(arc, 0xFFFEF8, 3.5, pose.Surprise);
                g.Stroke(arc, 0x16151C, 1.55, pose.Surprise);
            }
        }
        if (pose.Sleep <= 0.55 || pose.Quiet) return;
        for (double offset = 0; offset <= 0.5; offset += 0.5)
        {
            double phase = (t * 0.42 + offset) % 1;
            double opacity = Smooth(phase * 6) * Smooth(5 * (1 - phase)) * pose.Sleep;
            var save = g.Save();
            g.TranslateTransform((float)(yaw > 0 ? 55 - 16 * phase : 73 + 16 * phase), (float)(62 - 32 * phase));
            g.Rotate(0.16 * Sin(t * 2 + offset * 6));
            double r = 3.7 + phase * 2.4;
            using var z = new Shape().Move(-r, -r).Line(r, -r).Line(-r, r).Line(r, r);
            g.Stroke(z, 0xFFFEF8, 5, opacity);
            g.Stroke(z, 0x16151C, 2.6, opacity);
            g.Restore(save);
        }
    }

    public void Dispose() => fur?.Dispose();
}
