import AppKit

private extension PointerColor {
    var yarnColor: Int {
        switch self {
        case .honey: 0xE1B851
        case .black: 0x34313A
        default: color
        }
    }
}

struct YarnPose: Equatable {
    var roll = 0.0
    var bearing = 0.4
    var wave = 0.0
    var sway = 0.0
}

struct YarnMotion {
    private var previous: CGPoint?
    private var pose = YarnPose()
    private var lastMove = -Double.infinity
    private var momentum = 0.0

    mutating func sample(at now: Double, point: CGPoint) -> YarnPose {
        defer { previous = point }
        guard let previous else { return pose }

        // Only the free end swings. Keep the ball and the curve at the last real position.
        let elapsed = max(0, now - lastMove)
        let t = max(0, elapsed - 1.0 / 30)
        var current = pose
        current.sway = 0
        if t < 0.4 {
            let swing = momentum * 0.23 * sin(24 * t) * exp(-8.5 * t)
            current.sway = (pose.sway * exp(-25 * elapsed) + swing) * (1 - smooth((t - 0.28) / 0.12))
        }
        guard point != previous else { return current }

        let dx = point.x - previous.x
        let dy = previous.y - point.y // AppKit coordinates to flipped drawing coordinates.
        let travel = hypot(dx, dy)
        let direction = abs(dx) >= abs(dy) ? dx : dy
        // Accumulate recent travel across mouse events, independent of idle timer ticks.
        let decay = exp(-17 * elapsed)
        let pull = min(24, abs(momentum) * decay + travel * (1 + decay) / 2)
        momentum = copysign(pull, direction)
        lastMove = now
        pose.sway = current.sway
        pose.roll += copysign(min(travel / 17, 1.1), direction)
        pose.roll = pose.roll.truncatingRemainder(dividingBy: 2 * .pi)

        let turn = atan2(-dy, -dx) - pose.bearing
        pose.bearing += atan2(sin(turn), cos(turn)) * (1 - exp(-travel / 10))
        pose.wave = 1.6 * sin(pose.roll * 2)
        return pose
    }
}

final class PointerView: NSView {
    static let side = 68.0
    var isThread = false
    var mark = PointerMark.dot {
        didSet { if mark != oldValue { needsDisplay = true } }
    }
    var tint = PointerColor.honey {
        didSet { if tint != oldValue { needsDisplay = true } }
    }
    var yarn = YarnPose() {
        didSet { if yarn != oldValue { needsDisplay = true } }
    }
    var offset = CGPoint.zero {
        didSet { if offset != oldValue { needsDisplay = true } }
    }
    override var isFlipped: Bool { true }
    override var isOpaque: Bool { false }

    static func frame(at point: CGPoint, mark: PointerMark) -> CGRect {
        let side = mark == .yarn ? Self.side : 32.0
        return CGRect(x: point.x.rounded() - side / 2, y: point.y.rounded() - side / 2, width: side, height: side)
    }

    override func draw(_ dirtyRect: NSRect) {
        guard let c = NSGraphicsContext.current?.cgContext else { return }
        c.clear(bounds)
        c.saved {
            c.translateBy(x: bounds.midX + offset.x, y: bounds.midY + offset.y)
            if isThread {
                Self.drawThread(tint, yarn: yarn, in: c)
            } else if mark == .yarn {
                Self.drawBall(tint, yarn: yarn, in: c)
            } else {
                Self.draw(mark, tint: tint, in: c)
            }
        }
    }

    // Each shape shares the same click point at the origin.
    static func draw(_ mark: PointerMark, tint: PointerColor = .honey, yarn: YarnPose = YarnPose(), in c: CGContext) {
        guard mark != .standard else { return }
        if mark == .yarn {
            drawThread(tint, yarn: yarn, in: c)
            drawBall(tint, yarn: yarn, in: c)
            return
        }
        let path = shape { p in
            if mark == .dot {
                p.addPath(oval(0, 0, 3.25, 3.25))
            } else {
                p.move(0, -3.5)
                p.curve(2.1, -3.5, 4.6, -0.4, 4.6, 1.6)
                p.curve(4.6, 4.1, 2.3, 3.65, 0, 3.1)
                p.curve(-2.3, 3.65, -4.6, 4.1, -4.6, 1.6)
                p.curve(-4.6, -0.4, -2.1, -3.5, 0, -3.5)
                p.closeSubpath()
                for side in [-1.0, 1.0] {
                    p.addPath(oval(side * 2.3, -7.35, 1.45, 2.0))
                    p.addPath(oval(side * 6.35, -4.35, 1.35, 1.8))
                }
            }
        }
        c.setLineJoin(.round)
        c.stroke(path, 0xFFFFFF, 4)
        c.stroke(path, 0x191724, 2)
        c.paint(path, tint.color)
        c.paint(oval(0, 0, 1.2, 1.2), tint == .black ? 0xFFFFFF : 0x211F2A)
    }

    static func drawThread(_ tint: PointerColor, yarn: YarnPose, in c: CGContext) {
        c.saved {
            c.translateBy(x: 4.4, y: 11.3)
            c.scaleBy(x: 13.7, y: 5.2)
            let shadow = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB),
                                    colors: [rgb(0x251F2E, 0.26), rgb(0x251F2E, 0)] as CFArray, locations: nil)!
            c.drawRadialGradient(shadow, startCenter: .zero, startRadius: 0, endCenter: .zero,
                                 endRadius: 1, options: [])
        }
        strand(tint, yarn: yarn, outlined: true, in: c)
    }

    private static func strand(_ tint: PointerColor, yarn: YarnPose, outlined: Bool, in c: CGContext) {
        let sag = cos(yarn.bearing)
        let bend = 3.6 * pow(sin(yarn.bearing), 5)
        let path = shape { p in
            p.move(3, 8.2 * sag + 0.4 * bend)
            p.curve(6.6, 13.3 * sag + bend, 13.2, 10.9 * sag + yarn.wave + bend,
                    16.0, 5.3 * sag + yarn.wave)
            p.curve(20.3, -2.2 * sag + yarn.wave - 1.45 * bend,
                    24.6, 3.4 * sag - yarn.wave + 0.6 * bend + 0.45 * yarn.sway,
                    30, -yarn.wave + yarn.sway)
        }
        c.saved {
            c.setLineCap(.round)
            c.rotate(by: yarn.bearing)
            if outlined { c.stroke(path, 0xFFFEF9, 4.2) }
            if tint == .white { c.stroke(path, 0xB8AB9D, 2.2) }
            c.stroke(path, tint.yarnColor, 1.6)
        }
    }

    static func drawBall(_ tint: PointerColor, yarn: YarnPose, in c: CGContext) {
        let ball = oval(0, 0, 11, 11)
        let black = tint == .black
        let groove = black ? 0x040307 : 0x461A02
        c.setLineCap(.round)
        c.stroke(ball, 0xFFFEF9, 3.1)
        // Carry the yarn through the white rim where it leaves the ball.
        c.saved {
            c.addPath(oval(0, 0, 12.9, 12.9))
            c.clip()
            strand(tint, yarn: yarn, outlined: false, in: c)
        }
        c.paint(ball, tint.yarnColor)
        c.saved {
            c.addPath(ball)
            c.clip()
            c.saved {
                c.rotate(by: yarn.roll)
                // Short rounded grooves leave a little yarn between bundles.
                let strands = shape { p in
                    p.move(-6.7, -8.4)
                    p.quad(-4.4, -9.1, -1.7, -8.5)
                    p.move(-9, -5.6)
                    p.quad(-6.2, -7.1, -2.7, -6.3)
                    p.move(-10.5, -2.5)
                    p.quad(-8, -4.6, -3.8, -4.1)
                    p.move(-10.7, 0.9)
                    p.quad(-8.9, -1.7, -5, -1.6)

                    p.move(0, -11.1)
                    p.curve(-0.6, -7.6, -2.3, -3.8, -4.0, -1.25)
                    p.move(2.85, -10.8)
                    p.curve(2.2, -7.1, 0.4, -2.9, -1.85, 0.35)
                    p.move(5.45, -9.65)
                    p.curve(5.2, -6.5, 2.65, -1.25, 0.5, 1.9)
                    p.move(7.9, -7.9)
                    p.quad(7.1, -3.35, 3.15, 3.0)
                    p.move(9.85, -5.2)
                    p.quad(9.45, -1.4, 6.0, 3.7)
                    p.move(10.95, -1.0)
                    p.quad(10.4, 1.5, 8.7, 3.7)

                    p.move(-10.25, 4.0)
                    p.curve(-9.4, 0.7, -7.1, -1.6, -5.0, 0.4)
                    p.curve(-1.5, 4.0, 3.95, 6.6, 9.3, 5.15)
                    p.move(-8.9, 6.6)
                    p.curve(-8.7, 3.95, -7.45, 1.75, -6.0, 3.2)
                    p.curve(-3.25, 6.4, 1.45, 8.55, 7.15, 7.95)
                    p.move(-7.1, 8.45)
                    p.curve(-7.1, 6.5, -6.77, 6.0, -5.75, 7.02)
                    p.quad(-2.4, 10.0, 2.85, 10.35)
                }
                c.stroke(strands, groove, 0.91, black ? 0.80 : 0.37)
                c.translateBy(x: 0.39, y: 0.5)
                c.stroke(strands, 0xFFFFEC, 0.45, black ? 0.28 : 0.18)
            }
            let shade = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB),
                                   colors: [rgb(0xFFFAE5, black ? 0.10 : 0.14), rgb(0xFFFFFF, 0),
                                            rgb(0x321708, black ? 0.46 : 0.18)] as CFArray,
                                   locations: [0, 0.65, 1])!
            let light = CGPoint(x: -3, y: -4.8)
            c.drawRadialGradient(shade, startCenter: light, startRadius: 0, endCenter: light,
                                 endRadius: 16.5, options: .drawsAfterEndLocation)
        }
    }
}
