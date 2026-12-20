import AVFAudio
import Foundation

enum SoundEffect: Hashable {
    /// Crisp ascending two-note chime for a correct answer.
    case correct
    /// Soft muted descending interval for a wrong answer.
    case wrong
    /// Celebratory ascending triad arpeggio for passing a quiz (>= 60%).
    case lessonComplete
    /// Gentle empathetic descending cadence for a low quiz score (< 60%).
    case quizPoor
    /// Bright chord chime when closing the daily streak goal.
    case streakGoal
    /// Subtle crisp chime when marking a lesson as read.
    case lessonRead
}

/// Synthesizes soft, native-feeling marimba/chime UI feedback in memory and plays
/// through AVAudioPlayer with `.ambient` session so it respects the iPhone silent
/// switch and never pauses background music.
@MainActor
final class SoundService {
    static let shared = SoundService()

    var isEnabled: Bool = true

    private var cachedWAV: [SoundEffect: Data] = [:]
    private var activePlayer: AVAudioPlayer?
    private var sessionConfigured = false

    private init() {}

    func play(_ effect: SoundEffect) {
        guard isEnabled else { return }
        configureSessionIfNeeded()

        let data = cachedWAV[effect] ?? {
            let built = Self.synthesize(effect)
            cachedWAV[effect] = built
            return built
        }()

        do {
            let player = try AVAudioPlayer(data: data)
            player.volume = volume(for: effect)
            player.prepareToPlay()
            player.play()
            activePlayer = player
        } catch {
            // Audio playback is best-effort and never blocks UX.
        }
    }

    private func volume(for effect: SoundEffect) -> Float {
        switch effect {
        case .correct: 0.55
        case .wrong: 0.42
        case .lessonComplete: 0.65
        case .quizPoor: 0.45
        case .streakGoal: 0.68
        case .lessonRead: 0.48
        }
    }

    private func configureSessionIfNeeded() {
        guard !sessionConfigured else { return }
        sessionConfigured = true
        try? AVAudioSession.sharedInstance().setCategory(.ambient, options: [.mixWithOthers])
    }

    // MARK: - Procedural WAV Synthesis

    private struct Note {
        let frequency: Double
        let start: Double
        let duration: Double
        let gain: Double
    }

    private static func notes(for effect: SoundEffect) -> [Note] {
        switch effect {
        case .correct:
            // Warm C5 -> E5 chime
            return [
                Note(frequency: 523.25, start: 0.00, duration: 0.14, gain: 0.55),
                Note(frequency: 659.25, start: 0.075, duration: 0.22, gain: 0.65),
            ]
        case .wrong:
            // Soft muted E4 -> C4
            return [
                Note(frequency: 329.63, start: 0.00, duration: 0.12, gain: 0.45),
                Note(frequency: 261.63, start: 0.09, duration: 0.20, gain: 0.50),
            ]
        case .lessonComplete:
            // Bright ascending major arpeggio C5 -> E5 -> G5 -> C6
            return [
                Note(frequency: 523.25, start: 0.00, duration: 0.22, gain: 0.45),
                Note(frequency: 659.25, start: 0.08, duration: 0.24, gain: 0.50),
                Note(frequency: 783.99, start: 0.16, duration: 0.26, gain: 0.55),
                Note(frequency: 1046.50, start: 0.24, duration: 0.42, gain: 0.65),
            ]
        case .quizPoor:
            // Gentle empathetic descending cadence G4 -> F4 -> D4
            return [
                Note(frequency: 392.00, start: 0.00, duration: 0.16, gain: 0.42),
                Note(frequency: 349.23, start: 0.13, duration: 0.18, gain: 0.42),
                Note(frequency: 293.66, start: 0.26, duration: 0.30, gain: 0.48),
            ]
        case .streakGoal:
            // Sparkling major-7th milestone chord C5 -> E5 -> G5 -> B5 -> C6
            return [
                Note(frequency: 523.25, start: 0.00, duration: 0.36, gain: 0.38),
                Note(frequency: 659.25, start: 0.06, duration: 0.38, gain: 0.42),
                Note(frequency: 783.99, start: 0.12, duration: 0.40, gain: 0.45),
                Note(frequency: 987.77, start: 0.18, duration: 0.38, gain: 0.38),
                Note(frequency: 1046.50, start: 0.24, duration: 0.50, gain: 0.55),
            ]
        case .lessonRead:
            // Crisp two-note confirmation G5 -> C6
            return [
                Note(frequency: 783.99, start: 0.00, duration: 0.12, gain: 0.42),
                Note(frequency: 1046.50, start: 0.065, duration: 0.24, gain: 0.52),
            ]
        }
    }

    private static func synthesize(_ effect: SoundEffect) -> Data {
        let sampleRate: Double = 44_100
        let sequence = notes(for: effect)
        let totalDuration = (sequence.map { $0.start + $0.duration }.max() ?? 0.3) + 0.04
        let frameCount = Int(totalDuration * sampleRate)

        var mix = [Double](repeating: 0.0, count: frameCount)
        let twoPi = 2.0 * Double.pi

        for note in sequence {
            let startFrame = Int(note.start * sampleRate)
            let noteFrames = Int(note.duration * sampleRate)
            let attackFrames = max(1, Int(0.008 * sampleRate))

            for i in 0..<noteFrames {
                let idx = startFrame + i
                guard idx < frameCount else { break }
                let t = Double(i) / sampleRate
                let progress = Double(i) / Double(max(1, noteFrames))

                // Fast linear attack + smooth exponential decay for bell/marimba feel
                let attack = i < attackFrames ? (Double(i) / Double(attackFrames)) : 1.0
                let decay = exp(-4.8 * progress)
                let env = attack * decay

                // Fundamental sine + subtle 2nd harmonic warmth
                let fundamental = sin(twoPi * note.frequency * t)
                let harmonic = 0.18 * sin(twoPi * note.frequency * 2.0 * t) * exp(-7.0 * progress)
                mix[idx] += (fundamental + harmonic) * env * note.gain
            }
        }

        // Soft-clip normalize into 16-bit signed PCM
        var pcm = Data(capacity: frameCount * 2)
        for sample in mix {
            let clamped = max(-1.0, min(1.0, tanh(sample)))
            var int16 = Int16(clamped * 32_767.0).littleEndian
            withUnsafeBytes(of: &int16) { pcm.append(contentsOf: $0) }
        }

        return wrapWAV(pcmData: pcm, sampleRate: UInt32(sampleRate), channels: 1, bitsPerSample: 16)
    }

    private static func wrapWAV(
        pcmData: Data,
        sampleRate: UInt32,
        channels: UInt16,
        bitsPerSample: UInt16
    ) -> Data {
        let byteRate = sampleRate * UInt32(channels) * UInt32(bitsPerSample / 8)
        let blockAlign = channels * (bitsPerSample / 8)
        let dataSize = UInt32(pcmData.count)
        let riffSize = 36 + dataSize

        var wav = Data(capacity: 44 + pcmData.count)
        wav.append(contentsOf: "RIFF".utf8)
        appendLE(&wav, riffSize)
        wav.append(contentsOf: "WAVE".utf8)
        wav.append(contentsOf: "fmt ".utf8)
        appendLE(&wav, UInt32(16))           // PCM chunk size
        appendLE(&wav, UInt16(1))            // PCM format
        appendLE(&wav, channels)
        appendLE(&wav, sampleRate)
        appendLE(&wav, byteRate)
        appendLE(&wav, blockAlign)
        appendLE(&wav, bitsPerSample)
        wav.append(contentsOf: "data".utf8)
        appendLE(&wav, dataSize)
        wav.append(pcmData)
        return wav
    }

    private static func appendLE<T: FixedWidthInteger>(_ data: inout Data, _ value: T) {
        var le = value.littleEndian
        withUnsafeBytes(of: &le) { data.append(contentsOf: $0) }
    }
}
