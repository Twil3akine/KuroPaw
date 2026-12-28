import CoreGraphics
import Foundation

/// Blends projected, tapered strokes into one soft silhouette, including a single outside border.
struct Silhouette {
    private let side: Int
    private let scale: Float
    private var distances: [Float]

    init(resolution: Double) {
        side = min(1024, max(60, Int(resolution.rounded(.up))))
        scale = Float(side) / 128
        distances = [Float](repeating: 1000, count: side * side)
    }

    /// Distance to the current surface in drawing units. Negative inside the coat.
    func distance(at point: CGPoint) -> Double {
        let x = min(side - 1, max(0, Int(Float(point.x) * scale)))
        let y = min(side - 1, max(0, Int(Float(point.y) * scale)))
        return Double(distances[y * side + x])
    }

    mutating func segment(_ from: CGPoint, _ to: CGPoint, _ r1: Double, _ r2: Double, blend: Double = 3) {
        let ax = Float(from.x), ay = Float(from.y)
        let bx = Float(to.x), by = Float(to.y)
        let a = Float(r1), b = Float(r2)
        let k = Float(blend)
        let margin = max(a, b) + 5 + k
        let x0 = max(0, Int((min(ax, bx) - margin) * scale))
        let x1 = min(side, Int((max(ax, bx) + margin) * scale) + 1)
        let y0 = max(0, Int((min(ay, by) - margin) * scale))
        let y1 = min(side, Int((max(ay, by) + margin) * scale) + 1)
        guard x1 > x0 && y1 > y0 else { return }

        let length = hypotf(bx - ax, by - ay)
        let ux = (bx - ax) / max(length, 0.0001)
        let uy = (by - ay) / max(length, 0.0001)
        let slope = max(-1, min(1, (a - b) / max(length, 0.0001)))
        let sine = sqrtf(max(0, 1 - slope * slope))
        let circle = length <= abs(a - b) + 0.001
        let pitch = 1 / scale
        let factor = 0.25 / k
        let width = side
        distances.withUnsafeMutableBufferPointer { buffer in
            for row in y0..<y1 {
                let y = (Float(row) + 0.5) * pitch
                let dy = y - ay
                let start = row * width
                for col in x0..<x1 {
                    let x = (Float(col) + 0.5) * pitch
                    let dx = x - ax
                    let along = dx * ux + dy * uy
                    let across = abs(dx * uy - dy * ux)
                    let plane = along * sine - across * slope
                    let d: Float
                    if circle ? a >= b : plane <= 0 {
                        d = sqrtf(dx * dx + dy * dy) - a
                    } else if circle || plane >= length * sine {
                        d = sqrtf((x - bx) * (x - bx) + (y - by) * (y - by)) - b
                    } else {
                        d = along * slope + across * sine - a
                    }
                    let old = buffer[start + col]
                    let overlap = max(0, k - abs(d - old))
                    buffer[start + col] = min(d, old) - factor * overlap * overlap
                }
            }
        }
    }

    func paint(_ context: CGContext, outline: Bool, shading: Bool) {
        let border: Float = outline ? 3.35 : 0
        var pixels = Data(count: side * side * 4)
        pixels.withUnsafeMutableBytes { bytes in
            let out = bytes.bindMemory(to: UInt8.self)
            for i in distances.indices {
                let d = distances[i]
                let opacity = min(1, 0.5 - (d - border) * scale)
                if opacity <= 0 { continue }
                let rim = outline ? min(1, max(0, 0.5 + d * scale)) : 0
                let soft = shading ? 6 * max(0, 1 + min(d, 0) * 0.35) : 0
                let value = (6 + soft) * (1 - rim)
                out[4 * i] = UInt8((value + 254 * rim) * opacity)
                out[4 * i + 1] = UInt8((value + 253 * rim) * opacity)
                out[4 * i + 2] = UInt8((value + 3 + 242 * rim) * opacity)
                out[4 * i + 3] = UInt8(255 * opacity)
            }
        }
        let image = CGImage(width: side, height: side, bitsPerComponent: 8, bitsPerPixel: 32,
                            bytesPerRow: 4 * side, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                            bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
                            provider: CGDataProvider(data: pixels as CFData)!, decode: nil,
                            shouldInterpolate: true, intent: .defaultIntent)!
        context.saved {
            context.translateBy(x: 0, y: 128)
            context.scaleBy(x: 1, y: -1)
            context.draw(image, in: CGRect(x: 0, y: 0, width: 128, height: 128))
        }
    }
}
