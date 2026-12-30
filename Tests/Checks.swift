import AppKit
import AVFAudio
import SwiftUI

@main @MainActor
struct Checks {
    static let screen = CGRect(x: 0, y: 0, width: 1440, height: 900)
    static let point = CGPoint(x: 715, y: 400)

    static func main() {
        checkMotion()
        checkClicks()
        checkPosition()
        checkGap()
        checkStopAndClick(.dot)
        checkStopAndClick(.yarn)
        checkRenders()
        checkSounds()
        checkPointer()
        checkYarn()
        checkPreferences()
        checkPanel()
        print("All KuroPaw checks passed.")
    }

    static func checkMotion() {
        var cat = Motion(now: 0)
        var options = Options()
        func sample(_ time: Double, _ p: CGPoint = point) -> Pose {
            cat.sample(at: time, pointer: p, within: screen, options: options).pose
        }
        precondition(sample(0).sleep == 0)
        for step in 1...660 {
            let p = sample(Double(step) / 60)
            if step == 95 { precondition(p.sit == 1 && p.sleep == 0) }
            if step == 250 { precondition(p.relax == 1 && p.sit == 0 && p.sleep == 0) }
            if step == 660 { precondition(p.sleep == 1 && cat.frameRate(at: 11) < 10) }
        }
        for step in 1...20 {
            let p = sample(11 + Double(step) / 60, CGPoint(x: 715 + step * 9, y: 400))
            if step == 20 { precondition(p.sleep == 0 && p.walk > 0.98 && p.yaw > 0.7) }
        }
        precondition(cat.frameRate(at: 11.35) == 60)
        cat.scroll(-2, at: 12)
        let forward = sample(12.29)
        precondition(forward.tuck == 1 && forward.roll < 0)
        precondition(sample(12.8).tuck == 0)
        cat.scroll(3, at: 13)
        precondition(sample(13.29).roll > 0)
        _ = sample(14)
        for i in 0..<6 {
            _ = sample(14 + Double(i) * 0.07, CGPoint(x: i % 2 == 0 ? 820 : 610, y: 400))
            if i == 3 { precondition(sample(14.26, CGPoint(x: 610, y: 400)).surprise > 0) }
        }
        precondition(sample(15.2).dizzy == 1)
        precondition(sample(16.8).dazed == 0)
        options.quiet = true
        options.napDelay = 0
        cat.scroll(1, at: 17)
        precondition(sample(17.3).tuck == 0)
        precondition(sample(17.31, .zero).walk == 0)
        for i in 0...30 { precondition(sample(60 + Double(i)).sleep == 0) }
        print("OK  walking, sitting, loafing, sleep, wake, scroll, shakes, quiet mode")
    }

    static func checkClicks() {
        for (mask, paw) in [(1, -1.0), (2, 1.0), (4, 0.0), (3, 0.0)] {
            var cat = Motion(now: 0)
            func sample(_ time: Double) -> Pose {
                cat.sample(at: time, pointer: point, within: screen, options: Options()).pose
            }
            _ = sample(0)
            cat.buttons(mask, at: 0.01)
            let tap = sample(0.1)
            precondition(tap.paw == paw && tap.tap > 0.95 && tap.hold == 0)
            precondition(sample(0.29).hold == 1)
            cat.scroll(-1, at: 0.37)
            precondition(sample(0.53).tuck == 0)
            cat.buttons(0, at: 0.6)
            precondition(sample(0.64).hold > 0 && sample(0.9).hold == 0)
            cat.buttons(mask, at: 0.91)
            cat.buttons(0, at: 0.93)
            precondition(sample(1.0).tap > 0.98)
        }
        print("OK  left, right, middle, simultaneous buttons, brief click, drag and release")
    }

    static func checkPosition() {
        for screen in [screen, CGRect(x: -1280, y: -600, width: 1280, height: 720)] {
            for gap in [Options.distances.lowerBound, Options.distances.upperBound] {
                for size in [Options.sizes.lowerBound, Options.sizes.upperBound] {
                    var cat = Motion(now: 0)
                    let options = Options(size: size, gap: gap)
                    let points: [CGPoint] = [
                        CGPoint(x: screen.midX, y: screen.midY),
                        CGPoint(x: screen.minX, y: screen.minY), CGPoint(x: screen.maxX, y: screen.minY),
                        CGPoint(x: screen.minX, y: screen.maxY), CGPoint(x: screen.maxX, y: screen.maxY)
                    ]
                    for (i, location) in points.enumerated() {
                        let p = cat.sample(at: Double(i), pointer: location, within: screen, options: options)
                        precondition(screen.contains(p.frame) && p.frame.width == size)
                    }
                }
            }
        }
        print("OK  placement at all four corners and on a display with negative coordinates")
    }

    static func checkGap() {
        for mark in PointerMark.allCases {
            for size in [36.0, 90.0, 112.0] {
                var options = Options(size: size, gap: 0, pointer: mark)
                var cat = Motion(now: 0)
                func sample(_ t: Double, _ position: CGPoint = point) -> Placement {
                    cat.sample(at: t, pointer: position, within: screen, options: options)
                }
                // A long horizontal approach makes a point of extra spacing visible on the x axis.
                for step in 0...90 {
                    _ = sample(Double(step) / 60, CGPoint(x: point.x + 7 * Double(step - 90), y: point.y))
                }
                let closest = sample(1.6)
                for (i, gap) in [4.0, 5.0, 24.0, 48.0, Options.distances.upperBound, 0.0].enumerated() {
                    let t = 2.0 + Double(i)
                    options.gap = gap
                    let adjusted = sample(t)
                    precondition(abs(closest.frame.midX - adjusted.frame.midX - gap) <= 1)
                    precondition(adjusted.frame.size == closest.frame.size)
                    precondition(adjusted.pose.yaw > 1.5)
                    cat.buttons(1, at: t + 0.01)
                    precondition(sample(t + 0.05).frame == adjusted.frame)
                    cat.buttons(0, at: t + 0.1)
                    precondition(sample(t + 0.98).frame == adjusted.frame)
                }
            }
        }
        print("OK  live distance changes in both directions for all pointer modes and three cat sizes")
    }

    static func checkStopAndClick(_ mark: PointerMark) {
        var count = 0
        for size in [36.0, 66.0, 112.0] {
            for mask in [1, 2, 4] {
                let options = Options(size: size, napDelay: 5, pointer: mark)
                var stops: [CGPoint] = []
                for index in 0..<16 {
                    let angle = Double(index) * .pi / 8
                    var cat = Motion(now: 0)
                    func step(_ frame: Int, _ remaining: Double = 0) -> Placement {
                        let p = CGPoint(x: point.x - cos(angle) * remaining, y: point.y - sin(angle) * remaining)
                        return cat.sample(at: Double(frame) / 60, pointer: p, within: screen, options: options)
                    }
                    for frame in 0..<60 { _ = step(frame, Double(60 - frame) * 6.0) }
                    let stop = step(60)
                    precondition(!stops.contains(stop.frame.origin), "Approach directions collapsed to one point")
                    stops.append(stop.frame.origin)
                    for frame in 61...680 {
                        let now = Double(frame) / 60
                        switch frame {
                        case 61, 100, 650: cat.buttons(mask, at: now)
                        case 67, 140, 653: cat.buttons(0, at: now)
                        case 178: cat.scroll(1, at: now)
                        default: break
                        }
                        let sample = step(frame)
                        precondition(sample.frame == stop.frame, "Stationary pointer moved the cat")
                        precondition(sample.pose.yaw == stop.pose.yaw, "Stationary pointer turned the cat")
                        if sample.pose.tap > 0 {
                            let paw = mask == 1 ? -1.0 : mask == 2 ? 1.0 : 0.0
                            precondition(sample.pose.paw == paw, "View direction switched the striking paw")
                        }
                        if frame == 625 { precondition(sample.pose.sleep == 1) }
                    }
                    count += 1
                }
            }
        }
        print("OK  \(count) \(mark) paths: no translation or turn on stop, click, hold, scroll, sleep and wake")
    }

    nonisolated static func checkRenders() {
        let size = 132
        let rect = CGRect(x: 0, y: 0, width: size, height: size)
        let context = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: size * 4,
                                space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        let pixels = context.data!.assumingMemoryBound(to: UInt8.self)
        context.translateBy(x: 0, y: Double(size))
        context.scaleBy(x: 1, y: -1)
        var count = 0
        func draw(_ pose: Pose, _ style: Appearance = Appearance()) {
            context.clear(rect)
            CatArt(c: context, coat: style, pose: pose).draw(in: rect)
            var opaque = 0
            for j in 0..<size {
                for index in [j, (size - 1) * size + j, j * size, (j + 1) * size - 1] {
                    precondition(pixels[index * 4 + 3] < 100, "Clipped pose \(pose)")
                }
                if pixels[4 * (j * size + size / 2) + 3] > 220 { opaque += 1 }
            }
            precondition(opaque > 5, "Missing cat \(pose)")
            count += 1
        }
        for i in 0..<360 {
            let t = Double(i) / 30
            let yaw = (Double(i % 60) / 60 - 0.5) * 2 * .pi
            let side = i % 2 == 0 ? 1.0 : -1.0
            draw(Pose(time: t, yaw: yaw))
            draw(Pose(time: t, yaw: yaw, stride: t * 16, walk: 1))
            for paw in [-1.0, 0, 1] { draw(Pose(time: t, yaw: yaw, tap: 1, paw: paw)) }
            draw(Pose(time: t, yaw: yaw, hold: 1))
            var roll = Pose(time: t, yaw: yaw)
            roll.turn(t.truncatingRemainder(dividingBy: 0.61), direction: side)
            draw(roll)
            draw(Pose(time: t, yaw: yaw, relax: 1, sleep: 1))
            draw(Pose(time: t, yaw: yaw, sit: 1))
            let progress = Double(i % 25) / 24
            draw(Pose(time: t, yaw: yaw, sit: progress))
            draw(Pose(time: t, yaw: yaw, sit: 1 - progress, relax: progress))
            draw(Pose(time: t, yaw: 0.67 * side, surprise: 1))
            var tumble = Pose(time: t, yaw: side * 1.03)
            tumble.tumble(t.truncatingRemainder(dividingBy: 2.12))
            draw(tumble)
        }
        for color in Eyes.allCases {
            draw(Pose(time: 1.0), Appearance(eyes: color, shading: false, outline: false))
        }
        // The same strike must reach forward in profile and stay inside the
        // torso when viewed from behind, including during the return stroke.
        let plain = Appearance(shading: false, outline: false)
        for paw in [-1.0, 0, 1] {
            for sign in [-1.0, 1] {
                draw(Pose(time: 1, yaw: sign * .pi / 2, tap: 1, paw: paw), plain)
                let tipX = sign > 0 ? 112 : 19
                precondition(pixels[4 * (99 * size + tipX) + 3] > 180, "Missing forward strike")
                for i in 0...24 {
                    var pose = Pose(time: Double(i) / 60, yaw: sign * .pi, paw: paw)
                    pose.swat(pose.time)
                    draw(pose, plain)
                    for row in 74...101 {
                        for col in 0..<size where abs(col - size / 2) > 22 {
                            precondition(pixels[4 * (row * size + col) + 3] < 50,
                                         "Paw or impact marks sticking out behind the cat")
                        }
                    }
                }
            }
        }
        print("OK  consistent paw choice, side reach and rear occlusion for both paws")
        // Read both profiles from the rump towards the shoulders, without a
        // shadow or outline that could mask a gap underneath the folded legs.
        for yaw in [-Double.pi / 2, Double.pi / 2] {
            for i in 0..<60 {
                draw(Pose(time: Double(i) / 12, yaw: yaw, sit: 1),
                     Appearance(shading: false, outline: false))
                var previous = size
                for x in 36...55 {
                    let col = yaw > 0 ? x : size - 1 - x
                    let top = (0..<size).first { pixels[4 * ($0 * size + col) + 3] > 180 } ?? size
                    precondition(top < size && top <= previous + 1, "Raised tail root in seated profile")
                    previous = top
                }
                for col in 54...77 {
                    precondition(pixels[4 * (105 * size + col) + 3] > 180, "Gap under seated cat")
                }
            }
        }
        print("OK  seated back contour and folded hind legs in both profiles")
        print("OK  \(count) rendered frames, including gestures and full rotation")
    }

    static func checkSounds() {
        var cat = Motion(now: 0)
        func sample(_ time: Double, _ p: CGPoint = point, quiet: Bool = false) -> SoundCue? {
            cat.sample(at: time, pointer: p, within: screen, options: Options(quiet: quiet)).sound
        }
        precondition(sample(0) == nil)
        for mask in [1, 2, 4] {
            let t = Double(mask)
            precondition(cat.buttons(mask, at: t) == (mask == 2 ? .right : .left))
            precondition(sample(t) == nil)
            precondition(cat.buttons(mask, at: t + 0.05) == nil)
            precondition(sample(t + 0.1) == nil)
            precondition(cat.buttons(0, at: t + 0.2) == nil)
            precondition(sample(t + 0.23) == nil)
        }
        // Both edges can arrive before a frame, even with reduced motion.
        precondition(cat.buttons(1, at: 5) == .left)
        precondition(cat.buttons(0, at: 5.005) == nil)
        precondition(cat.buttons(1, at: 5.012) == .left)
        precondition(sample(5.02, quiet: true) == nil)
        precondition(cat.buttons(3, at: 5.04) == .right)
        precondition(cat.buttons(2, at: 5.05) == nil)
        precondition(cat.buttons(0, at: 5.06) == nil)
        cat.scroll(1, at: 6)
        precondition(sample(6.01) == .roll)
        cat.scroll(3, at: 6.18)
        precondition(sample(6.19) == nil)
        cat.scroll(1, at: 7)
        precondition(sample(7.01, quiet: true) == nil && sample(7.08) == nil)
        for steps in [4, 6] {
            cat = Motion(now: 0)
            _ = sample(0)
            var calls = [SoundCue]()
            for i in 0...100 {
                let x = min(i, steps - 1).isMultiple(of: 2) ? 800.0 : 600.0
                if let cue = sample(Double(i + 1) * 0.06, CGPoint(x: x, y: 400)) { calls.append(cue) }
            }
            precondition(calls == (steps == 4 ? [.chirp] : [.meow]))
        }
        var timing = SoundTiming()
        precondition(timing.accept(.left, at: 0) && timing.accept(.right, at: 0.01))
        precondition(timing.accept(.left, at: 0.08))
        precondition(timing.accept(.roll, at: 1))
        precondition(timing.accept(.left, at: 1.02, gesturePlaying: true))
        precondition(timing.accept(.right, at: 1.15, gesturePlaying: true))
        precondition(!timing.accept(.chirp, at: 1.2) && !timing.accept(.roll, at: 1.7))
        precondition(timing.accept(.meow, at: 2))
        precondition(timing.accept(.right, at: 2.2, gesturePlaying: true))
        precondition(!timing.accept(.roll, at: 2.5, gesturePlaying: true))
        precondition(!timing.accept(.chirp, at: 4))
        precondition(timing.accept(.chirp, at: 5.01))
        for cue in SoundCue.allCases {
            let file = URL(fileURLWithPath: "Resources/\(cue.rawValue).wav")
            let audio = try! AVAudioPlayer(contentsOf: file)
            precondition(audio.duration > 0.05 && audio.duration <= 0.41 && audio.numberOfChannels == 1)
        }
        print("OK  five effects, rapid clicks during rolls and calls, holds, releases and quiet mode")
    }

    static func checkPointer() {
        let size = Int(PointerView.side) * 4
        let context = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8,
                                bytesPerRow: size * 4, space: CGColorSpaceCreateDeviceRGB(),
                                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        context.translateBy(x: CGFloat(size / 2), y: CGFloat(size / 2))
        context.scaleBy(x: 4, y: 4)
        let pixels = context.data!.assumingMemoryBound(to: UInt8.self)
        let half = PointerView.side / 2
        let bounds = CGRect(x: -half, y: -half, width: 2 * half, height: 2 * half)
        let middle = (size / 2 * size + size / 2) * 4
        precondition(PointerColor(rawValue: 5) == .white && PointerColor.black.rawValue == 6)
        for mark in PointerMark.allCases {
            var variants = Set<Data>()
            for color in PointerColor.allCases {
                context.clear(bounds)
                PointerView.draw(mark, tint: color, in: context)
                let data = Data(bytes: pixels, count: size * size * 4)
                if mark == .standard {
                    precondition(data.allSatisfy { $0 == 0 })
                    continue
                }
                precondition(pixels[middle + 3] == 255)
                if mark != .yarn {
                    precondition(color == .black ? pixels[middle] > 235 : pixels[middle] < 48)
                }
                precondition(variants.insert(data).inserted, "Pointer colors must render distinctly")
                // Room for a half-point subpixel correction on all sides.
                for i in 0..<size {
                    for index in [i, (size - 1) * size + i, i * size, i * size + size - 1] {
                        precondition(pixels[index * 4 + 3] == 0, "Clipped pointer")
                    }
                }
            }
        }
        for i in 0..<96 {
            let angle = 2 * Double.pi * Double(i) / 96
            let sign = i.isMultiple(of: 2) ? 1.0 : -1.0
            let pose = YarnPose(roll: angle, bearing: angle, wave: sign * 1.6, sway: -sign * 5)
            context.clear(bounds)
            context.saved {
                context.translateBy(x: 0.5, y: -0.5)
                PointerView.draw(.yarn, tint: .black, yarn: pose, in: context)
            }
            precondition(pixels[middle + 3] == 255)
            // The loose strand should cross the white border, even on a tight turn.
            let connected = (0..<360).contains { degree in
                let radians = Double(degree) * .pi / 180
                let x = Int((half + 0.5 + 11.8 * cos(radians)) * 4)
                let y = Int((half + 0.5 + 11.8 * sin(radians)) * 4)
                let index = (y * size + x) * 4
                return pixels[index + 3] > 240 && pixels[index] < 100
            }
            precondition(connected, "The ball's white rim split the yarn")
            for x in 0..<size {
                for i in [x, (size - 1) * size + x, x * size, x * size + size - 1] {
                    precondition(pixels[i * 4 + 3] == 0, "Clipped yarn strand")
                }
            }
        }
        print("OK  21 custom pointers, black contrast, centered yarn and rotating thread bounds")
    }

    static func checkYarn() {
        var motion = YarnMotion()
        precondition(motion.sample(at: 0, point: point) == YarnPose())
        var pose = YarnPose()
        for i in 1...24 {
            let p = CGPoint(x: point.x + 3 * Double(i), y: point.y)
            pose = motion.sample(at: Double(i) / 60, point: p)
            let frame = PointerView.frame(at: p, mark: .yarn)
            precondition(frame.midX == p.x && frame.midY == p.y)
        }
        precondition(pose.roll > 0 && cos(pose.bearing) < -0.98)
        for i in 1...24 {
            let p = CGPoint(x: point.x + 3 * Double(24 - i), y: point.y)
            pose = motion.sample(at: Double(i + 24) / 60, point: p)
        }
        precondition(abs(pose.roll) < 0.001 && cos(pose.bearing) > 0.98)
        var stops = Set<Int>()
        for i in 0..<72 {
            let angle = Double(i) * .pi / 36
            var yarn = YarnMotion()
            for step in 0...24 {
                let distance = 3 * Double(step - 24)
                let p = CGPoint(x: point.x + distance * cos(angle), y: point.y + distance * sin(angle))
                pose = yarn.sample(at: Double(step - 24) / 60, point: p)
            }
            precondition(cos(pose.bearing + angle) < -0.99, "The strand should trail the approach")
            let bearing = atan2(sin(pose.bearing), cos(pose.bearing))
            stops.insert(Int((bearing * 36 / .pi).rounded()))
            let first = yarn.sample(at: 0.085, point: point)
            let rebound = yarn.sample(at: 0.215, point: point)
            precondition(abs(first.sway) > 1 && abs(first.sway) < 2)
            precondition(first.sway * rebound.sway < 0 && abs(rebound.sway) < abs(first.sway))
            let rest = YarnPose(roll: pose.roll, bearing: pose.bearing, wave: pose.wave)
            for sample in [first, rebound] {
                precondition(sample.roll == rest.roll && sample.bearing == rest.bearing && sample.wave == rest.wave)
            }
            for frame in 27...600 {
                precondition(yarn.sample(at: Double(frame) / 60, point: point) == rest, "Settled yarn moved again")
            }
        }
        precondition(stops.count == 72, "Distinct approaches collapsed to fixed resting positions")
        func coast(speed: Double, hz: Int) -> YarnMotion {
            var yarn = YarnMotion()
            for frame in -hz...0 {
                let t = Double(frame) / Double(hz)
                let p = CGPoint(x: point.x + speed * t, y: point.y)
                let moving = yarn.sample(at: t, point: p)
                precondition(abs(moving.sway) < 0.001, "Recoil during continuous travel")
            }
            return yarn
        }
        for rate in [30, 60, 120, 1000] {
            var slow = coast(speed: 60, hz: rate)
            var fast = coast(speed: 400, hz: rate)
            let small = slow.sample(at: 0.085, point: point)
            let large = fast.sample(at: 0.085, point: point)
            precondition((0.2...0.8).contains(small.sway) && (3...3.6).contains(large.sway))
            let next = CGPoint(x: point.x - 1, y: point.y)
            let resumed = fast.sample(at: 0.085, point: next)
            precondition(resumed.sway == large.sway && resumed.roll != large.roll)
            precondition(fast.sample(at: 0.6, point: next).sway == 0)
        }
        print("OK  yarn rotation, reversal, tip recoil, decay and 72 distinct resting directions")
    }

    static func checkPreferences() {
        let identifier = "local.kuropaw.test." + UUID().uuidString
        let storage = UserDefaults(suiteName: identifier)!
        defer { storage.removePersistentDomain(forName: identifier) }
        // Older saves included a position picker. Keep the other preferences.
        let old = #"{"appearance":{"eyes":3,"shading":true,"outline":false},"size":71,"gap":4,"quiet":false,"napDelay":30,"position":2}"#
        storage.set(Data(old.utf8), forKey: "catPreferences")
        let settings = Settings(storage: storage)
        precondition(settings.options == Options(appearance: Appearance(eyes: .pearl, outline: false),
                                                  size: 71, napDelay: 30))
        let prior = #"{"appearance":{"eyes":2,"shading":false,"outline":true},"size":64,"gap":9,"quiet":true,"napDelay":0,"pointer":2,"volume":10,"includeInScreenshots":true}"#
        let legacy = try! JSONDecoder().decode(Options.self, from: Data(prior.utf8))
        precondition(legacy.pointer == .paw && legacy.pointerColor == .honey && legacy.appearance.eyes == .sky)
        precondition(legacy.includeInScreenshots && legacy.volume == 10 && legacy.quiet)
        precondition(legacy.soundEnabled && legacy.playbackVolume == 10)
        settings.options.volume = 47
        settings.options.soundEnabled = false
        let muted = Settings(storage: storage)
        precondition(!muted.options.soundEnabled && muted.options.playbackVolume == 0)
        precondition(muted.options.volume == 47)
        muted.options.soundEnabled = true
        precondition(Settings(storage: storage).options.playbackVolume == 47)
        settings.options.soundEnabled = true
        settings.options.pointerColor = .black
        precondition(settings.options.appearance.eyes == .pearl)
        settings.options.appearance.eyes = .sky
        precondition(settings.options.pointerColor == .black)
        settings.options.gap = Options.distances.upperBound
        settings.options.size = 72
        settings.options.pointer = .yarn
        settings.options.volume = 0
        settings.options.includeInScreenshots = true
        settings.paused = true
        let readBack = Settings(storage: storage)
        precondition(settings.options == readBack.options && !readBack.paused)
        precondition(!readBack.options.soundEnabled && readBack.options.playbackVolume == 0)
        readBack.options.soundEnabled = true
        precondition(readBack.options.playbackVolume == Options().volume)
        settings.options.volume = 105
        precondition(Settings(storage: storage).options.volume == Options().volume)
        settings.options.volume = 100
        settings.options.size = -320
        precondition(Settings(storage: storage).options.size == Options().size)
        print("OK  legacy preferences, saved volume and mute, transient pause, invalid size fallback")
    }

    static func checkPanel() {
        let app = NSApplication.shared
        app.setActivationPolicy(.prohibited)
        let identifier = "local.kuropaw.layout." + UUID().uuidString
        let storage = UserDefaults(suiteName: identifier)!
        defer { storage.removePersistentDomain(forName: identifier) }
        let settings = Settings(storage: storage)
        settings.options = Options(size: 112, gap: Options.distances.upperBound, napDelay: 0,
                                   pointer: .yarn, volume: 100, includeInScreenshots: true)
        let normal = NSHostingView(rootView: SettingsView(settings: settings, quit: {})).fittingSize
        settings.options.soundEnabled = false
        let muted = NSHostingView(rootView: SettingsView(settings: settings, quit: {})).fittingSize
        precondition(muted == normal)
        settings.paused = true
        let paused = NSHostingView(rootView: SettingsView(settings: settings, quit: {})).fittingSize
        settings.options.pointer = .standard
        let standard = NSHostingView(rootView: SettingsView(settings: settings, quit: {})).fittingSize
        precondition(normal == paused && normal == standard)
        precondition((320...360).contains(normal.width) && (360...420).contains(normal.height))
        print("OK  settings spacing and stable size for long values, mute, pause and standard pointer")
        let cat = DesktopCat()
        var options = Options(volume: 0)
        func visible(_ id: String) -> NSWindow? {
            let window = app.windows.first { $0.identifier?.rawValue == id && $0.isVisible }
            if let window {
                let behavior = window.collectionBehavior
                precondition(behavior.contains([.stationary, .canJoinAllSpaces, .ignoresCycle]))
                precondition(behavior.isDisjoint(with: [.transient, .managed]))
            }
            return window
        }
        for capture in [false, true, false, true, false] {
            options.includeInScreenshots = capture
            cat.apply(options, enabled: true)
            RunLoop.current.run(until: Date().addingTimeInterval(0.04))
            let panel = visible("cat")!
            let pointer = visible("pointer")!
            precondition(panel.frame.width == options.size && pointer.level.rawValue > panel.level.rawValue)
            for window in [panel, pointer] {
                precondition(window.ignoresMouseEvents && !window.canBecomeKey && !window.canBecomeMain)
                precondition(window.sharingType == (capture ? .readOnly : .none))
                let info = CGWindowListCopyWindowInfo([.optionIncludingWindow], CGWindowID(window.windowNumber))
                let state = (info as? [[String: Any]])?.first?["kCGWindowSharingState"] as? Int
                precondition(state == (capture ? 1 : 0), "Incorrect sharing state on WindowServer")
            }
            let marker = pointer.contentView as! PointerView
            precondition(abs(marker.offset.x) <= 0.5 && abs(marker.offset.y) <= 0.5)
        }
        options.pointer = .paw
        cat.apply(options, enabled: true)
        precondition((visible("pointer")?.contentView as? PointerView)?.mark == .paw)
        options.pointer = .yarn
        options.pointerColor = .black
        for capture in [false, true, false] {
            options.includeInScreenshots = capture
            cat.apply(options, enabled: true)
            let thread = visible("thread")!
            let ball = visible("pointer")!
            let panel = visible("cat")!
            precondition(thread.level < panel.level && panel.level < ball.level)
            precondition(thread.ignoresMouseEvents && !thread.canBecomeKey && !thread.canBecomeMain)
            precondition(thread.frame == ball.frame && thread.sharingType == (capture ? .readOnly : .none))
            let strand = thread.contentView as! PointerView
            precondition(strand.isThread && strand.tint == .black && strand.yarn == (ball.contentView as! PointerView).yarn)
        }
        let yarn = visible("pointer")?.contentView as? PointerView
        precondition(yarn?.mark == .yarn && yarn?.tint == .black)
        precondition(visible("pointer")?.frame.width == CGFloat(PointerView.side))
        options.quiet = true
        cat.apply(options, enabled: true)
        precondition(yarn?.yarn == YarnPose())
        precondition((visible("thread")?.contentView as? PointerView)?.yarn == YarnPose())
        cat.apply(options, enabled: false)
        precondition(visible("thread") == nil && visible("pointer") == nil)
        cat.apply(options, enabled: true)
        precondition(visible("thread") != nil)
        options.pointer = .dot
        cat.apply(options, enabled: true)
        precondition(visible("thread") == nil && visible("pointer")?.frame.width == 32)
        options.pointer = .standard
        cat.apply(options, enabled: true)
        precondition(visible("cat") != nil && visible("pointer") == nil)
        options.pointer = .dot
        cat.apply(options, enabled: false)
        precondition(visible("cat") == nil && visible("pointer") == nil)
        options.size = 44
        cat.apply(options, enabled: true)
        precondition(visible("cat")?.frame.width == 44 && visible("pointer") != nil)
        cat.excludedFrame = { .infinite }
        cat.apply(options, enabled: true)
        precondition(visible("cat") == nil && visible("pointer") != nil)
        cat.stop()
        precondition(visible("pointer") == nil)
        print("OK  Mission Control panel flags, click-through, pointers, capture, pause/resume and settings exclusion")
    }
}
