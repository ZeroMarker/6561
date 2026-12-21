import AVFoundation
import AudioToolbox
import Foundation

enum SoundType {
    case move, merge, combo, win, gameOver, undo, start, invalid
}

/// Plays short synthesized tones with `AVAudioPlayer`.
/// `AVAudioEngine` started from a background thread deadlocks Core Audio on the
/// iOS Simulator (`Initialize: RPC timeout. Apparently deadlocked. Aborting now.`).
final class SoundManager {
    private var enabled = true
    private var players: [AVAudioPlayer] = []
    private let playbackQueue = DispatchQueue(label: "com.game6561.sound")

    init() {
        playbackQueue.async {
            let session = AVAudioSession.sharedInstance()
            do {
                try session.setCategory(.ambient, mode: .default, options: [.mixWithOthers])
                try session.setActive(true)
            } catch {
                // Sound is optional; keep the game playable if the session fails.
            }
        }
    }

    func setEnabled(_ enabled: Bool) {
        self.enabled = enabled
        if !enabled {
            playbackQueue.async { [weak self] in
                self?.players.forEach { $0.stop() }
                self?.players.removeAll()
            }
        }
    }

    func play(_ type: SoundType) {
        guard enabled else { return }

        switch type {
        case .move:
            playTone(frequency: 200, duration: 0.1, volume: 0.1)
        case .merge:
            playTone(frequency: 400, duration: 0.15, volume: 0.15)
            AudioServicesPlaySystemSound(1519)
        case .combo:
            playTone(frequency: 600, duration: 0.2, volume: 0.2)
        case .win:
            playTone(frequency: 523.25, duration: 0.3, volume: 0.1)
            playbackQueue.asyncAfter(deadline: .now() + 0.1) { [weak self] in
                self?.playTone(frequency: 659.25, duration: 0.3, volume: 0.1)
            }
            playbackQueue.asyncAfter(deadline: .now() + 0.2) { [weak self] in
                self?.playTone(frequency: 783.99, duration: 0.3, volume: 0.1)
            }
            AudioServicesPlaySystemSound(kSystemSoundID_Vibrate)
        case .gameOver:
            playTone(frequency: 150, duration: 0.5, volume: 0.2, waveform: .sawtooth)
        case .undo:
            playTone(frequency: 300, duration: 0.08, volume: 0.1)
        case .start:
            playTone(frequency: 440, duration: 0.2, volume: 0.1)
        case .invalid:
            playTone(frequency: 100, duration: 0.1, volume: 0.05)
        }
    }

    private func playTone(frequency: Double, duration: Double, volume: Float, waveform: Waveform = .sine) {
        playbackQueue.async { [weak self] in
            guard let self = self, self.enabled else { return }
            let data = Self.makeWAV(frequency: frequency, duration: duration, volume: volume, waveform: waveform)
            do {
                let player = try AVAudioPlayer(data: data)
                player.volume = 1
                player.prepareToPlay()
                player.play()
                self.players.append(player)
                self.players.removeAll { !$0.isPlaying && $0 !== player }
            } catch {
                // Ignore playback failures so a missing audio route cannot crash the game.
            }
        }
    }

    static func makeWAV(frequency: Double, duration: Double, volume: Float, waveform: Waveform) -> Data {
        let sampleRate = 44100
        let totalSamples = max(1, Int(Double(sampleRate) * duration))
        var samples = [Int16](repeating: 0, count: totalSamples)

        for i in 0..<totalSamples {
            let t = Double(i) / Double(sampleRate)
            let raw: Double
            switch waveform {
            case .sawtooth:
                raw = 2.0 * (frequency * t - floor(frequency * t)) - 1.0
            case .sine:
                raw = sin(2.0 * .pi * frequency * t)
            }
            let scaled = max(-1.0, min(1.0, raw * Double(volume) * 0.5))
            samples[i] = Int16(scaled * Double(Int16.max))
        }

        let dataSize = totalSamples * MemoryLayout<Int16>.size
        var data = Data()
        data.reserveCapacity(44 + dataSize)

        func appendASCII(_ string: String) {
            data.append(contentsOf: string.utf8)
        }
        func appendUInt16(_ value: UInt16) {
            var le = value.littleEndian
            withUnsafeBytes(of: &le) { data.append(contentsOf: $0) }
        }
        func appendUInt32(_ value: UInt32) {
            var le = value.littleEndian
            withUnsafeBytes(of: &le) { data.append(contentsOf: $0) }
        }

        appendASCII("RIFF")
        appendUInt32(UInt32(36 + dataSize))
        appendASCII("WAVE")
        appendASCII("fmt ")
        appendUInt32(16)
        appendUInt16(1) // PCM
        appendUInt16(1) // mono
        appendUInt32(UInt32(sampleRate))
        appendUInt32(UInt32(sampleRate * 2))
        appendUInt16(2)
        appendUInt16(16)
        appendASCII("data")
        appendUInt32(UInt32(dataSize))
        samples.withUnsafeBytes { data.append(contentsOf: $0) }
        return data
    }

    enum Waveform { case sine, sawtooth }
}
