using System;
using System.Drawing;
using static System.Math;
using static KuroPaw.Curves;

namespace KuroPaw;

internal static class Curves
{
    internal static double Unit(double x) => Max(0, Min(1, x));
    internal static double Smooth(double value)
    {
        double x = Unit(value);
        return x * x * (3 - 2 * x);
    }
    internal static double Length(double x, double y) => Sqrt(x * x + y * y);
    internal static double Angle(double a) => Atan2(Sin(a), Cos(a));
}

internal enum Cue { None, Left, Right, Roll, Meow, Chirp }

internal struct Pose
{
    public double Time, Yaw, Stride, Walk, Tap, Paw, Hold, Sit, Relax, Sleep, Tuck, Roll, Surprise, Dazed, Dizzy;
    public bool Quiet;
}

internal class Motion
{
    private Point? previous;
    private double lastTime, lastActivity, lastMove = double.NegativeInfinity;
    private double downAt = double.NegativeInfinity, upAt = double.NegativeInfinity;
    private double paw = -1, lastHold;
    private Cue pending;
    private double turnAt = double.NegativeInfinity, turnDirection = 1;
    private double shakeAt = double.NegativeInfinity, fellAt = double.NegativeInfinity;
    private double lastReversal = double.NegativeInfinity, sweep;
    private int reversals;
    private double stride, energy, sleeping, sitting, settling;
    private readonly Follower follower = new();
    internal int Pressed { get; private set; }

    internal Motion(double now) => lastTime = lastActivity = now;

    // Handle the down edge even if both edges arrive between animation frames.
    internal Cue Buttons(int mask, double now)
    {
        if (mask == Pressed) return Cue.None;
        int down = mask & ~Pressed;
        lastActivity = now;
        Pressed = mask;
        if (down != 0)
        {
            paw = mask == 1 ? -1 : mask == 2 ? 1 : 0;
            pending = Cue.None;
            downAt = now;
            turnAt = shakeAt = fellAt = double.NegativeInfinity;
            return down == 2 ? Cue.Right : Cue.Left;
        }
        if (Pressed == 0)
        {
            lastHold = Smooth((now - downAt - 0.105) / 0.13);
            upAt = now;
        }
        return Cue.None;
    }

    internal void Scroll(double delta, double now)
    {
        if (delta == 0 || Pressed != 0) return;
        lastActivity = now;
        if (now - turnAt < 0.68) return;
        turnAt = now;
        pending = Cue.Roll;
        fellAt = shakeAt = double.NegativeInfinity;
        turnDirection = Sign(delta);
    }

    internal (Rectangle Frame, Pose Pose, Cue Sound) Sample(double now, Point point, Rectangle screen, Options o, double scale)
    {
        double prior = lastTime;
        double dt = Min(Max(now - prior, 0.001), 0.1);
        double dx = (point.X - (previous?.X ?? point.X)) / scale;
        double dy = (point.Y - (previous?.Y ?? point.Y)) / scale;
        previous = point;
        lastTime = now;
        double distance = Length(dx, dy);
        if (distance > 0.1)
        {
            lastMove = lastActivity = now;
            stride += Min(distance / (o.Size * 0.21), dt * 22);
            energy = Min(1, energy + distance / 16);
            if (Pressed == 0) CheckShake(dx, now);
        }
        else energy *= Exp(-dt * 11);
        if (Pressed != 0) lastActivity = now;
        double idle = now - lastActivity;
        bool nap = o.NapDelay != 0 && idle >= o.NapDelay;
        bool canRest = now - fellAt > 2;
        sleeping = Unit(sleeping + (nap ? dt * 1.85 : -dt * 7));
        sitting = Unit(sitting + (idle >= 0.86 && canRest ? dt * 2.7 : -dt * 8));
        settling = Unit(settling + (idle >= 2.85 && canRest ? dt * 2.6 : -dt * 7));

        double press = now - downAt;
        var pose = new Pose
        {
            Time = now, Quiet = o.Quiet, Sleep = Smooth(sleeping), Relax = Smooth(settling),
            Paw = paw, Tap = Smooth(press / 0.075) * (1 - Smooth((press - 0.14) / 0.23)),
            Hold = Pressed != 0 ? Smooth((press - 0.105) / 0.13) : lastHold * (1 - Smooth((now - upAt) / 0.17))
        };
        pose.Sit = Smooth(sitting) * (1 - pose.Relax);
        if (!o.Quiet)
        {
            double t = Unit((now - turnAt) / 0.61);
            pose.Tuck = Smooth(t * 4) * Smooth((1 - t) * 4);
            pose.Roll = turnDirection * 2 * PI * Smooth((t - 0.09) / 0.82);
            double shake = now - shakeAt, fall = now - fellAt;
            pose.Surprise = Smooth(shake / 0.08) * (1 - Smooth((shake - 0.22) / 0.49));
            pose.Dazed = Smooth(fall / 0.13) * (1 - Smooth((fall - 1.7) / 0.35));
            pose.Dizzy = Smooth((fall - 0.29) / 0.37) * (1 - Smooth((fall - 1.44) / 0.5));
            double busy = Max(Max(pose.Tuck, pose.Tap), Max(Max(pose.Hold, pose.Surprise), Max(pose.Relax, pose.Dazed)));
            pose.Walk = Smooth(energy) * (1 - busy);
            pose.Stride = stride;
        }
        double awake = 1 - pose.Sleep;
        pose.Tap *= awake;
        pose.Hold *= awake;
        pose.Tuck *= awake;
        pose.Surprise *= awake;
        var frame = follower.Place(point, screen, o, scale);
        pose.Yaw = follower.Yaw + pose.Surprise * 0.16 * Sin(38 * now);
        if (prior < shakeAt + 0.25 && now >= shakeAt + 0.25) pending = Cue.Chirp;
        var sound = o.Quiet ? Cue.None : pending;
        pending = Cue.None;
        return (frame, pose, sound);
    }

    private void CheckShake(double dx, double now)
    {
        if (now - lastReversal > 0.22)
        {
            reversals = 0;
            sweep = 0;
            lastReversal = now;
        }
        if (dx * sweep < 0)
        {
            if (Abs(sweep) >= 26)
            {
                reversals++;
                lastReversal = now;
            }
            sweep = dx;
        }
        else sweep += dx;
        if (now - fellAt <= 2.25 || now - turnAt <= 0.7) return;
        if (reversals >= 5)
        {
            fellAt = now;
            pending = Cue.Meow;
            shakeAt = double.NegativeInfinity;
            reversals = 0;
        }
        else if (reversals >= 3 && now - shakeAt > 1) shakeAt = now;
    }

    internal int Interval(double now)
    {
        if (now - lastMove < 0.45 || now - downAt < 0.45 || now - upAt < 0.23 ||
            now - turnAt < 0.72 || now - shakeAt < 0.8 || now - fellAt < 2.12 ||
            sitting is > 0 and < 1 || sleeping is > 0 and < 1 || settling is > 0 and < 1) return 16;
        return sleeping == 1 ? 166 : 66;
    }
}

// The footprint depends only on travel and layout, never on the current pose.
internal sealed class Follower
{
    private Point? last;
    private Rectangle lastScreen, frame;
    private double x, y, lastGap, lastBase;
    internal double Yaw { get; private set; } = -0.67;

    internal Rectangle Place(Point point, Rectangle screen, Options o, double scale)
    {
        int size = (int)Round(o.Size * scale);
        bool yarn = o.Pointer == PointerMark.Yarn;
        double gap = (o.Gap + (yarn ? 10 : 0)) * scale;
        double half = size / 2.0, baseline = size * (yarn ? 0.07 : 0.14);
        bool changed = lastGap != gap || lastBase != baseline || lastScreen != screen || frame.Width != size;
        if (!changed && last == point) return frame;
        double radius = size * 0.42 + gap;
        if (!last.HasValue || changed || Length(point.X - x, point.Y - y) > radius)
        {
            double angle = last.HasValue && Length(point.X - x, point.Y - y) > 0.01
                ? Atan2(point.X - x, point.Y - y) : Yaw;
            x = point.X - radius * Sin(angle);
            y = point.Y - radius * Cos(angle);
        }
        x = Min(Max(x, screen.Left + half), screen.Right - half);
        y = Min(Max(y, screen.Top + half + baseline), screen.Bottom - half + baseline);
        double dx = point.X - x, dy = point.Y - y;
        if (Length(dx, dy) > 1.5 * scale)
        {
            double travel = Length(point.X - (last?.X ?? point.X), point.Y - (last?.Y ?? point.Y));
            double step = changed ? 1 : Min(1, travel / Max(6 * scale, size * 0.09));
            Yaw = Angle(Yaw + step * Angle(Atan2(dx, dy) - Yaw));
        }
        lastScreen = screen;
        last = point;
        lastGap = gap;
        lastBase = baseline;
        frame = new Rectangle((int)Round(x - half), (int)Round(y - baseline - half), size, size);
        return frame;
    }
}

internal struct YarnPose
{
    public double Roll, Bearing, Wave, Sway;
}

internal sealed class YarnMotion
{
    private Point? previous;
    private YarnPose pose = new() { Bearing = 0.4 };
    private double lastMove = double.NegativeInfinity, momentum;

    internal YarnPose Sample(double now, Point point, double scale)
    {
        var prior = previous;
        previous = point;
        if (!prior.HasValue) return pose;
        double elapsed = Max(0, now - lastMove);
        double t = Max(0, elapsed - 1.0 / 30);
        var current = pose;
        current.Sway = 0;
        if (t < 0.4)
        {
            double swing = momentum * 0.23 * Sin(24 * t) * Exp(-8.5 * t);
            current.Sway = (pose.Sway * Exp(-25 * elapsed) + swing) * (1 - Smooth((t - 0.28) / 0.12));
        }
        if (point == prior.Value) return current;
        double dx = (point.X - prior.Value.X) / scale, dy = (point.Y - prior.Value.Y) / scale;
        double travel = Length(dx, dy);
        double direction = Sign(Abs(dx) >= Abs(dy) ? dx : dy);
        double decay = Exp(-17 * elapsed);
        momentum = direction * Min(24, Abs(momentum) * decay + travel * (1 + decay) / 2);
        lastMove = now;
        pose.Sway = current.Sway;
        pose.Roll = (pose.Roll + direction * Min(travel / 17, 1.1)) % (2 * PI);
        pose.Bearing += Angle(Atan2(-dy, -dx) - pose.Bearing) * (1 - Exp(-travel / 10));
        pose.Wave = 1.6 * Sin(pose.Roll * 2);
        return pose;
    }
}
