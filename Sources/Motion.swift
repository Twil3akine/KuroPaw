import CoreGraphics
import Foundation

enum PointerMark: Int, Codable, CaseIterable {
    case standard, dot, paw, yarn
}

enum PointerColor: Int, Codable, CaseIterable {
    case honey, pink, mint, blue, violet, white, black

    var title: String {
        switch self {
        case .honey: "金色"
        case .pink: "ピンク"
        case .mint: "ミント"
        case .blue: "水色"
        case .violet: "紫"
        case .white: "白"
        case .black: "黒"
        }
    }

    var color: Int {
        switch self {
        case .honey: 0xFFCB50
        case .pink: 0xFF779C
        case .mint: 0x5DE1B8
        case .blue: 0x68C8FF
        case .violet: 0xB299FF
        case .white: 0xFFFDF8
        case .black: 0x09090B
        }
    }
}

struct Options: Equatable, Codable {
    var appearance = Appearance()
    var size = 66.0
    var gap = 4.0
    var quiet = false
    var napDelay = 10
    var pointer = PointerMark.dot
    var pointerColor = PointerColor.honey
    var volume = 30.0
    var muted = false
    var includeInScreenshots = false

    var soundEnabled: Bool {
        get { !muted && volume > 0 }
        set {
            muted = !newValue
            if newValue && volume == 0 { volume = Options().volume }
        }
    }

    var playbackVolume: Double { soundEnabled ? volume : 0 }

    static let sizes = 36.0...112.0
    static let distances = 0.0...72.0
    static let napDelays = [5, 10, 15, 30, 60, 0]
    static let volumes = 0.0...100.0
}

extension Options {
    // Keep choices made before the pointer, effects and capture controls existed.
    init(from decoder: Decoder) throws {
        self.init()
        let values = try decoder.container(keyedBy: CodingKeys.self)
        appearance = try values.decode(Appearance.self, forKey: .appearance)
        size = try values.decode(Double.self, forKey: .size)
        gap = try values.decode(Double.self, forKey: .gap)
        quiet = try values.decode(Bool.self, forKey: .quiet)
        napDelay = try values.decode(Int.self, forKey: .napDelay)
        pointer = try values.decodeIfPresent(PointerMark.self, forKey: .pointer) ?? pointer
        pointerColor = try values.decodeIfPresent(PointerColor.self, forKey: .pointerColor) ?? pointerColor
        volume = try values.decodeIfPresent(Double.self, forKey: .volume) ?? volume
        muted = try values.decodeIfPresent(Bool.self, forKey: .muted) ?? muted
        includeInScreenshots = try values.decodeIfPresent(Bool.self, forKey: .includeInScreenshots) ?? includeInScreenshots
    }
}

struct Placement {
    let frame: CGRect
    let pose: Pose
    let sound: SoundCue?
}

/// State of the current gesture. All times are measured on the same monotonic clock.
struct Motion {
    private var previous: CGPoint?
    private var previousTime: Double
    private var pendingSound: SoundCue?
    private var lastActivity: Double
    private var lastMotion = -Double.infinity
    private var downAt = -Double.infinity
    private var upAt = -Double.infinity
    private(set) var pressed = 0
    private var paw = -1.0
    private var lastHold = 0.0
    private var turnAt = -Double.infinity
    private var turnDirection = 1.0
    private var shakeAt = -Double.infinity
    private var fellAt = -Double.infinity
    private var lastReversal = -Double.infinity
    private var reversals = 0
    private var sweep = 0.0
    private var follower = Follower()
    private var stride = 0.0
    private var energy = 0.0
    private var sleeping = 0.0
    private var sitting = 0.0
    private var settling = 0.0

    init(now: Double) {
        previousTime = now
        lastActivity = now
    }

    // A press can begin and end between frames. Return its sound immediately.
    @discardableResult
    mutating func buttons(_ mask: Int, at now: Double) -> SoundCue? {
        guard mask != pressed else { return nil }
        let down = mask & ~pressed
        lastActivity = now
        pressed = mask
        if down != 0 {
            paw = mask == 1 ? -1 : mask == 2 ? 1 : 0
            pendingSound = nil
            downAt = now
            turnAt = -.infinity
            shakeAt = -.infinity
            fellAt = -.infinity
            return down == 2 ? .right : .left
        } else if pressed == 0 {
            lastHold = smooth((now - downAt - 0.105) / 0.13)
            upAt = now
        }
        return nil
    }

    mutating func scroll(_ delta: Double, at now: Double) {
        guard delta != 0 && pressed == 0 else { return }
        lastActivity = now
        if now - turnAt >= 0.68 {
            turnAt = now
            pendingSound = .roll
            fellAt = -.infinity
            shakeAt = -.infinity
            turnDirection = delta > 0 ? 1 : -1
        }
    }

    mutating func sample(at now: Double, pointer: CGPoint, within screen: CGRect, options: Options) -> Placement {
        let lastSample = previousTime
        let dt = min(max(now - previousTime, 0.001), 0.1)
        let dx = pointer.x - (previous?.x ?? pointer.x)
        let dy = pointer.y - (previous?.y ?? pointer.y)
        previous = pointer
        previousTime = now
        let size = options.size
        let distance = hypot(dx, dy)
        if distance > 0.1 {
            lastMotion = now
            lastActivity = now
            stride += min(distance / (size * 0.21), dt * 22)
            energy = min(1, energy + distance / 16)
            if pressed == 0 { checkShake(dx, now: now) }
        } else {
            energy *= exp(-dt * 11)
        }
        if pressed != 0 { lastActivity = now }
        let idle = now - lastActivity
        let nap = options.napDelay != 0 && idle >= Double(options.napDelay)
        sleeping = unit(sleeping + (nap ? dt * 1.85 : -dt * 7))
        let freeToRest = now - fellAt > 2
        sitting = unit(sitting + (idle >= 0.86 && freeToRest ? dt * 2.7 : -dt * 8))
        settling = unit(settling + (idle >= 2.85 && freeToRest ? dt * 2.6 : -dt * 7))

        var pose = Pose(time: now)
        pose.quiet = options.quiet
        pose.sleep = smooth(sleeping)
        pose.relax = smooth(settling)
        pose.sit = smooth(sitting) * (1 - pose.relax)
        pose.paw = paw
        pose.swat(now - downAt)
        pose.hold = pressed != 0 ? smooth((now - downAt - 0.105) / 0.13)
                                 : lastHold * (1 - smooth((now - upAt) / 0.17))
        if !options.quiet {
            pose.turn(now - turnAt, direction: turnDirection)
            pose.perkUp(now - shakeAt)
            pose.tumble(now - fellAt)
            let free = 1 - max(pose.tuck, pose.tap, pose.hold, pose.surprise, pose.relax, pose.dazed)
            pose.walk = smooth(energy) * free
            pose.stride = stride
        }
        let awake = 1 - pose.sleep
        pose.tap *= awake
        pose.hold *= awake
        pose.tuck *= awake
        pose.surprise *= awake

        let frame = follower.place(pointer: pointer, within: screen, options: options)
        pose.yaw = follower.yaw + pose.surprise * 0.16 * sin(38 * now)
        // A quick continued shake becomes a tumble. Play just one of the two calls.
        if lastSample < shakeAt + 0.25 && now >= shakeAt + 0.25 { pendingSound = .chirp }
        let sound = options.quiet ? nil : pendingSound
        pendingSound = nil
        return Placement(frame: frame, pose: pose, sound: sound)
    }

    private mutating func checkShake(_ dx: Double, now: Double) {
        if now - lastReversal > 0.22 {
            reversals = 0
            sweep = 0
            lastReversal = now
        }
        if dx * sweep < 0 {
            if abs(sweep) >= 26 {
                reversals += 1
                lastReversal = now
            }
            sweep = dx
        } else {
            sweep += dx
        }
        guard now - fellAt > 2.25 && now - turnAt > 0.7 else { return }
        if reversals >= 5 {
            fellAt = now
            pendingSound = .meow
            shakeAt = -.infinity
            reversals = 0
        } else if reversals >= 3 && now - shakeAt > 1 {
            shakeAt = now
        }
    }

    func frameRate(at now: Double) -> Double {
        if now - lastMotion < 0.45 || now - downAt < 0.45 || now - upAt < 0.23 ||
            now - turnAt < 0.72 || now - shakeAt < 0.8 || now - fellAt < 2.12 ||
            (0 < sitting && sitting < 1) ||
            (0 < sleeping && sleeping < 1) || (0 < settling && settling < 1) {
            return 60
        }
        return sleeping == 1 ? 6 : 15
    }
}

/// Geometry is independent of gestures and animation time. Once the pointer stops,
/// nothing in a click, a roll or an idle transition can move the cat's footprint.
private struct Follower {
    private var feet: CGPoint?
    private var lastPoint: CGPoint?
    private var lastScreen = CGRect.zero
    private var lastGap = 0.0
    private var frame = CGRect.zero
    private(set) var yaw = -0.67

    mutating func place(pointer: CGPoint, within screen: CGRect, options: Options) -> CGRect {
        let size = options.size
        let gap = options.gap + (options.pointer == .yarn ? 10 : 0)
        let changed = lastGap != gap || frame.width != size || lastScreen != screen
        guard changed || pointer != lastPoint else { return frame }
        let half = size / 2
        let base = size * (options.pointer == .yarn ? 0.07 : 0.14)
        let radius = size * 0.42 + gap
        var anchor = feet ?? CGPoint(x: pointer.x - sin(yaw) * radius,
                                     y: pointer.y + cos(yaw) * radius)
        let length = hypot(pointer.x - anchor.x, pointer.y - anchor.y)
        if length > radius || changed {
            let angle = length > 0.01 ? atan2(pointer.x - anchor.x, anchor.y - pointer.y) : yaw
            anchor = CGPoint(x: pointer.x - radius * sin(angle), y: pointer.y + radius * cos(angle))
        }
        anchor.x = min(max(anchor.x, screen.minX + half), screen.maxX - half)
        anchor.y = min(max(anchor.y, screen.minY + half - base), screen.maxY - half - base)
        let dx = pointer.x - anchor.x, dy = pointer.y - anchor.y
        if hypot(dx, dy) > 1.5 {
            let aim = atan2(dx, -dy)
            let delta = atan2(sin(aim - yaw), cos(aim - yaw))
            let travel = hypot(pointer.x - (lastPoint?.x ?? pointer.x), pointer.y - (lastPoint?.y ?? pointer.y))
            let step = changed ? 1 : min(1, travel / max(6, size * 0.09))
            yaw += step * delta
            yaw = atan2(sin(yaw), cos(yaw))
        }
        lastScreen = screen
        lastPoint = pointer
        lastGap = gap
        feet = anchor
        frame = CGRect(x: round(anchor.x - half), y: round(anchor.y + base - half), width: size, height: size)
        return frame
    }
}
