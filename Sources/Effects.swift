import AVFAudio
import Foundation

enum SoundCue: String, CaseIterable {
    case left = "Left", right = "Right", roll = "Roll", chirp = "Chirp", meow = "Meow"
}

struct SoundTiming {
    private var readyAt = -Double.infinity
    private var nextRoll = -Double.infinity
    private var nextCall = -Double.infinity

    mutating func accept(_ cue: SoundCue, at now: Double) -> Bool {
        guard now >= readyAt else { return false }
        switch cue {
        case .left, .right:
            readyAt = now + 0.1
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

@MainActor
final class Effects {
    private var players: [SoundCue: AVAudioPlayer] = [:]
    private var timing = SoundTiming()
    private var current: AVAudioPlayer?
    private var volume: Float = 0

    init(directory: URL? = Bundle.main.resourceURL) {
        guard let directory else { return }
        for cue in SoundCue.allCases {
            let file = directory.appendingPathComponent(cue.rawValue + ".wav")
            players[cue] = try? AVAudioPlayer(contentsOf: file)
        }
    }

    func setVolume(_ percent: Double) {
        volume = Float(unit(percent / 100))
        if volume == 0 { stop() }
        current?.volume = volume
    }

    func play(_ cue: SoundCue, at now: Double) {
        guard volume > 0, let player = players[cue], current?.isPlaying != true,
              timing.accept(cue, at: now) else { return }
        start(player)
    }

    func preview() {
        guard volume > 0, let player = players[.chirp] else { return }
        current?.stop()
        start(player)
    }

    private func start(_ player: AVAudioPlayer) {
        player.volume = volume
        player.currentTime = 0
        if player.play() { current = player }
    }

    func stop() {
        current?.stop()
        current = nil
        timing = SoundTiming()
    }
}
