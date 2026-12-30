// Optional build for animated cursor themes. Mission Control forces the system
// arrow on, even when CGDisplayHideCursor succeeds. Only replace that arrow,
// and never leave an invisible cursor if both processes are killed.
import AppKit

private struct Arrow {
    var size = CGSize.zero
    var hotspot = CGPoint.zero
    var frames: UInt = 0
    var duration: CGFloat = 0
    var images: CFArray

    static func marker() -> Arrow? {
        var images: [CGImage] = []
        for scale in [1, 2] {
            let side = 12 * scale
            guard let c = CGContext(data: nil, width: side, height: side, bitsPerComponent: 8,
                                    bytesPerRow: 4 * side, space: CGColorSpaceCreateDeviceRGB(),
                                    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
            c.clear(CGRect(x: 0, y: 0, width: side, height: side))
            c.scaleBy(x: CGFloat(scale), y: CGFloat(scale))
            c.setFillColor(CGColor(gray: 1, alpha: 1))
            c.fillEllipse(in: CGRect(x: 4, y: 4, width: 4, height: 4))
            c.setFillColor(CGColor(gray: 0.1, alpha: 1))
            c.fillEllipse(in: CGRect(x: 5, y: 5, width: 2, height: 2))
            guard let image = c.makeImage() else { return nil }
            images.append(image)
        }
        return Arrow(size: CGSize(width: 12, height: 12), hotspot: CGPoint(x: 6, y: 6),
                     frames: 1, images: images as CFArray)
    }

    func matches(_ other: Arrow) -> Bool {
        guard size == other.size, hotspot == other.hotspot, frames == other.frames,
              duration == other.duration, CFArrayGetCount(images) == CFArrayGetCount(other.images) else { return false }
        for (a, b) in zip(images as NSArray, other.images as NSArray) {
            guard let left = (a as! CGImage).dataProvider?.data,
                  let right = (b as! CGImage).dataProvider?.data, CFEqual(left, right) else { return false }
        }
        return true
    }
}

private func run() {
    typealias Connection = @convention(c) () -> Int32
    typealias Read = @convention(c) (Int32, UnsafePointer<CChar>, UnsafeMutablePointer<CGSize>,
        UnsafeMutablePointer<CGPoint>, UnsafeMutablePointer<UInt>, UnsafeMutablePointer<CGFloat>,
        UnsafeMutablePointer<Unmanaged<CFArray>?>) -> Int32
    typealias Register = @convention(c) (Int32, UnsafePointer<CChar>, Bool, Bool, CGSize, CGPoint,
        UInt, CGFloat, CFArray, UnsafeMutablePointer<Int32>) -> Int32
    let handle = UnsafeMutableRawPointer(bitPattern: -2)
    var input = stat()
    guard fstat(STDIN_FILENO, &input) == 0, (input.st_mode & S_IFMT) == S_IFIFO,
          let getID = dlsym(handle, "CGSMainConnectionID"),
          let copy = dlsym(handle, "CGSCopyRegisteredCursorImages"),
          let register = dlsym(handle, "CGSRegisterCursorWithImages") else { return }
    let connection = unsafeBitCast(getID, to: Connection.self)()
    let name = "com.apple.coregraphics.ArrowS"
    func current() -> Arrow? {
        var value = Arrow(images: [] as CFArray)
        var images: Unmanaged<CFArray>?
        guard unsafeBitCast(copy, to: Read.self)(connection, name, &value.size, &value.hotspot,
              &value.frames, &value.duration, &images) == 0, let images else { return nil }
        value.images = images.takeRetainedValue()
        return CFArrayGetCount(value.images) > 0 ? value : nil
    }
    func apply(_ value: Arrow) -> Bool {
        var seed: Int32 = 0
        return unsafeBitCast(register, to: Register.self)(connection, name, true, true, value.size,
            value.hotspot, value.frames, value.duration, value.images, &seed) == 0
    }
    guard connection != 0, let original = current(), original.frames > 1,
          let marker = Arrow.marker(), apply(marker) else { return }
    guard let installed = current(), installed.size == marker.size, installed.hotspot == marker.hotspot,
          installed.frames == 1 else { return }

    // The parent holds the write end only while its own pointer is visible.
    _ = FileHandle.standardInput.availableData
    // Respect theme changes made while KuroPaw was running.
    if let live = current(), live.matches(installed) {
        _ = apply(original)
    }
}

run()
