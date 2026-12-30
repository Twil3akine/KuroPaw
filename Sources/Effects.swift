import AVFAudio
import Foundation

enum SoundCue: String, CaseIterable {
    case left = "Left", right = "Right", roll = "Roll", chirp = "Chirp", meow = "Meow"

    var isClick: Bool { self == .left || self == .right }
}

struct SoundTiming {
    private var readyAt = -Double.infinity
    private var nextRoll = -Double.infinity
    private var nextCall = -Double.infinity

    mutating func accept(_ cue: SoundCue, at now: Double, gesturePlaying: Bool = false) -> Bool {
        guard cue.isClick || (!gesturePlaying && now >= readyAt) else { return false }
        switch cue {
        case .left, .right:
            return true
        case .roll:
            guard now >= nextRoll else { return false }
            nextRoll = now + 1.2
            readyAt = now + 0.32
        case .chirp, .meow:
            guard now >= nextCall else { return false }
            nextCall = now + 3
            readyAt = now + 0.41
        }
        return true
    }
}

// Starting the output device can block. After init, only this serial queue
// accesses the players and their state, in the order events arrived.
final class Effects: @unchecked Sendable {
    private let queue = DispatchQueue(label: "io.github.twil3akine.KuroPaw.effects", qos: .userInitiated)
    private var players: [SoundCue: AVAudioPlayer] = [:]
    private var timing = SoundTiming()
    private var gesture: AVAudioPlayer?
    private var volume: Float = 0

    init(directory: URL? = Bundle.main.resourceURL) {
        guard let directory else { return }
        for cue in SoundCue.allCases {
            let file = directory.appendingPathComponent(cue.rawValue + ".wav")
            players[cue] = try? AVAudioPlayer(contentsOf: file)
        }
    }

    func setVolume(_ percent: Double) {
        queue.async { [self] in
            volume = Float(unit(percent / 100))
            if volume == 0 { silence(); return }
            for player in players.values where player.isPlaying { player.volume = volume }
        }
    }

    func play(_ cue: SoundCue, at now: Double) {
        queue.async { [self] in
            guard volume > 0, let player = players[cue],
                  timing.accept(cue, at: now, gesturePlaying: gesture?.isPlaying == true) else { return }
            start(player, for: cue)
        }
    }

    func preview() {
        queue.async { [self] in
            guard volume > 0, let player = players[.chirp] else { return }
            gesture?.stop()
            start(player, for: .chirp)
        }
    }

    private func start(_ player: AVAudioPlayer, for cue: SoundCue) {
        player.volume = volume
        if player.currentTime > 0 { player.currentTime = 0 }
        if player.play(), !cue.isClick { gesture = player }
    }

    func stop() {
        queue.async { [self] in silence() }
    }

    private func silence() {
        for player in players.values { player.stop() }
        gesture = nil
        timing = SoundTiming()
    }
}
