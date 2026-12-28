import Foundation

enum Eyes: Int, CaseIterable, Codable {
    case gold, leaf, sky, pearl

    var title: String {
        switch self {
        case .gold: "金色"
        case .leaf: "若葉色"
        case .sky: "空色"
        case .pearl: "白"
        }
    }

    var color: Int {
        switch self {
        case .gold: 0xEEC557
        case .leaf: 0xB7DE72
        case .sky: 0x86D6FF
        case .pearl: 0xFFFBEB
        }
    }
}

struct Appearance: Equatable, Codable {
    var eyes: Eyes = .gold
    var shading = true
    var outline = true
}

func unit(_ value: Double) -> Double { min(1, max(0, value)) }
func smooth(_ value: Double) -> Double {
    let x = unit(value)
    return x * x * (3 - 2 * x)
}

struct Pose {
    var time: Double
    var yaw = -0.67
    var stride = 0.0
    var walk = 0.0
    var tap = 0.0
    var paw = -1.0
    var hold = 0.0
    var sit = 0.0
    var relax = 0.0
    var sleep = 0.0
    var tuck = 0.0
    var roll = 0.0
    var surprise = 0.0
    var dazed = 0.0
    var dizzy = 0.0
    var quiet = false

    mutating func swat(_ elapsed: Double) {
        tap = smooth(elapsed / 0.075) * (1 - smooth((elapsed - 0.14) / 0.23))
    }

    mutating func turn(_ elapsed: Double, direction: Double) {
        let t = unit(elapsed / 0.61)
        tuck = smooth(t * 4) * smooth((1 - t) * 4)
        roll = direction * 2 * .pi * smooth((t - 0.09) / 0.82)
    }

    mutating func perkUp(_ elapsed: Double) {
        surprise = smooth(elapsed / 0.08) * (1 - smooth((elapsed - 0.22) / 0.49))
    }

    mutating func tumble(_ elapsed: Double) {
        dazed = smooth(elapsed / 0.13) * (1 - smooth((elapsed - 1.7) / 0.35))
        dizzy = smooth((elapsed - 0.29) / 0.37) * (1 - smooth((elapsed - 1.44) / 0.5))
    }
}
