import CoreGraphics

extension CGMutablePath {
    func move(_ x: Double, _ y: Double) { move(to: CGPoint(x: x, y: y)) }
    func line(_ x: Double, _ y: Double) { addLine(to: CGPoint(x: x, y: y)) }
    func curve(_ x1: Double, _ y1: Double, _ x2: Double, _ y2: Double, _ x: Double, _ y: Double) {
        addCurve(to: CGPoint(x: x, y: y), control1: CGPoint(x: x1, y: y1),
                 control2: CGPoint(x: x2, y: y2))
    }
    func quad(_ x1: Double, _ y1: Double, _ x: Double, _ y: Double) {
        addQuadCurve(to: CGPoint(x: x, y: y), control: CGPoint(x: x1, y: y1))
    }
}

func shape(_ draw: (CGMutablePath) -> Void) -> CGPath {
    let p = CGMutablePath()
    draw(p)
    return p
}

func oval(_ x: Double, _ y: Double, _ rx: Double, _ ry: Double) -> CGPath {
    CGPath(ellipseIn: CGRect(x: x - rx, y: y - ry, width: 2 * rx, height: 2 * ry), transform: nil)
}

func rgb(_ hex: Int, _ alpha: Double = 1) -> CGColor {
    CGColor(srgbRed: Double((hex >> 16) & 255) / 255,
            green: Double((hex >> 8) & 255) / 255,
            blue: Double(hex & 255) / 255, alpha: alpha)
}

extension CGContext {
    func saved(_ body: () -> Void) {
        saveGState()
        body()
        restoreGState()
    }

    func paint(_ p: CGPath, _ color: Int, _ alpha: Double = 1) {
        setFillColor(rgb(color, alpha))
        addPath(p)
        fillPath()
    }

    func stroke(_ p: CGPath, _ color: Int, _ width: Double, _ alpha: Double = 1) {
        setStrokeColor(rgb(color, alpha))
        setLineWidth(width)
        addPath(p)
        strokePath()
    }

    func shade(_ p: CGPath, _ colors: [Int]) {
        let bounds = p.boundingBoxOfPath
        saved {
            addPath(p)
            clip()
            let ramp = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB),
                                  colors: colors.map { rgb($0) } as CFArray, locations: nil)!
            drawLinearGradient(ramp, start: CGPoint(x: bounds.midX, y: bounds.minY),
                               end: CGPoint(x: bounds.midX, y: bounds.maxY), options: [])
        }
    }

    func sparkle(x: Double, y: Double, radius: Double, color: Int, alpha: Double = 1) {
        saved {
            translateBy(x: x, y: y)
            scaleBy(x: radius * 0.81, y: radius)
            let star = shape { p in
                p.move(0, -1)
                p.quad(0.15, -0.12, 1, 0)
                p.quad(0.15, 0.12, 0, 1)
                p.quad(-0.15, 0.12, -1, 0)
                p.quad(-0.15, -0.12, 0, -1)
            }
            paint(star, color, alpha)
        }
    }
}
