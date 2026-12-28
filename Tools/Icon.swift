import AppKit

@main
enum Icon {
    static func main() throws {
        let directory = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
        for size in [16, 32, 128, 256, 512] {
            for scale in [1, 2] {
                let pixels = size * scale
                let context = CGContext(data: nil, width: pixels, height: pixels, bitsPerComponent: 8,
                                        bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
                let unit = Double(pixels) / 1024
                context.translateBy(x: 0, y: Double(pixels))
                context.scaleBy(x: unit, y: -unit)
                let bounds = CGRect(x: 100, y: 98, width: 824, height: 824)
                let tile = CGPath(roundedRect: bounds, cornerWidth: 187, cornerHeight: 187, transform: nil)
                context.saved {
                    context.setShadow(offset: CGSize(width: 0, height: -11 * unit), blur: 22 * unit,
                                      color: rgb(0x190C29, 0.36))
                    context.paint(tile, 0xEBAA46)
                }
                context.addPath(tile)
                context.clip()
                context.shade(tile, [0xFFF1AE, 0xFFD561, 0xED9B32])
                let cat = CatArt(c: context, coat: Appearance(outline: false), pose: Pose(time: 0.36, yaw: -0.55))
                cat.draw(in: CGRect(x: -90, y: 66, width: 1232, height: 1232))
                context.stroke(tile, 0xFFFFFF, 18, 0.24)
                let png = NSBitmapImageRep(cgImage: context.makeImage()!)
                let filename = "icon_\(size)x\(size)" + (scale == 1 ? "" : "@2x") + ".png"
                try png.representation(using: .png, properties: [:])!
                    .write(to: directory.appendingPathComponent(filename))
            }
        }
    }
}
