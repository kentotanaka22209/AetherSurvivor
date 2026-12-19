import AVFoundation
import UIKit

final class FeedbackService {
    static let shared = FeedbackService()

    var soundEnabled: Bool = true
    var hapticsEnabled: Bool = true

    private let engine = AVAudioEngine()
    private let playerNode = AVAudioPlayerNode()
    private var isEngineReady = false
    private let sampleRate: Double = 22050.0
    private var bufferCache: [SoundKind: AVAudioPCMBuffer] = [:]

    private let lightImpact = UIImpactFeedbackGenerator(style: .light)
    private let mediumImpact = UIImpactFeedbackGenerator(style: .medium)
    private let heavyImpact = UIImpactFeedbackGenerator(style: .heavy)
    private let notification = UINotificationFeedbackGenerator()

    enum SoundKind {
        case shoot
        case hit
        case gem
        case levelUp
        case dash
        case overdrive
        case bossWarning
        case evo
    }

    private init() {
        setupAudio()
    }

    private func setupAudio() {
        do {
            try AVAudioSession.sharedInstance().setCategory(.ambient, options: [.mixWithOthers])
            try AVAudioSession.sharedInstance().setActive(true)
            let format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1)!
            engine.attach(playerNode)
            engine.connect(playerNode, to: engine.mainMixerNode, format: format)
            try engine.start()
            isEngineReady = true
            preloadBuffers(format: format)
        } catch {
            isEngineReady = false
        }
    }

    private func preloadBuffers(format: AVAudioFormat) {
        bufferCache[.shoot] = makeTone(format: format, startFreq: 680, endFreq: 420, duration: 0.055, volume: 0.09, wave: .triangle)
        bufferCache[.hit] = makeTone(format: format, startFreq: 210, endFreq: 95, duration: 0.045, volume: 0.07, wave: .square)
        bufferCache[.gem] = makeTone(format: format, startFreq: 880, endFreq: 1320, duration: 0.075, volume: 0.08, wave: .sine)
        bufferCache[.levelUp] = makeChord(format: format, freqs: [523.25, 659.25, 783.99, 1046.5], duration: 0.32, volume: 0.14)
        bufferCache[.dash] = makeTone(format: format, startFreq: 300, endFreq: 900, duration: 0.11, volume: 0.11, wave: .triangle)
        bufferCache[.overdrive] = makeChord(format: format, freqs: [220, 440, 659.25, 880], duration: 0.45, volume: 0.16)
        bufferCache[.bossWarning] = makeTone(format: format, startFreq: 165, endFreq: 110, duration: 0.38, volume: 0.14, wave: .square)
        bufferCache[.evo] = makeChord(format: format, freqs: [587.33, 739.99, 880, 1174.66], duration: 0.42, volume: 0.16)
    }

    private enum Wave { case sine, square, triangle }

    private func makeTone(
        format: AVAudioFormat,
        startFreq: Double,
        endFreq: Double,
        duration: Double,
        volume: Float,
        wave: Wave
    ) -> AVAudioPCMBuffer? {
        let count = AVAudioFrameCount(sampleRate * duration)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: count) else { return nil }
        buffer.frameLength = count
        guard let channel = buffer.floatChannelData?[0] else { return nil }

        var phase = 0.0
        for i in 0..<Int(count) {
            let t = Double(i) / Double(count)
            let freq = startFreq + (endFreq - startFreq) * t
            phase += 2.0 * Double.pi * freq / sampleRate
            let raw: Double
            switch wave {
            case .sine:
                raw = sin(phase)
            case .square:
                raw = sin(phase) >= 0 ? 1.0 : -1.0
            case .triangle:
                raw = (2.0 / Double.pi) * asin(sin(phase))
            }
            let envelope = Float(1.0 - t)
            channel[i] = Float(raw) * volume * envelope
        }
        return buffer
    }

    private func makeChord(
        format: AVAudioFormat,
        freqs: [Double],
        duration: Double,
        volume: Float
    ) -> AVAudioPCMBuffer? {
        let count = AVAudioFrameCount(sampleRate * duration)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: count) else { return nil }
        buffer.frameLength = count
        guard let channel = buffer.floatChannelData?[0] else { return nil }

        for i in 0..<Int(count) {
            let t = Double(i) / Double(count)
            var sum = 0.0
            for (idx, freq) in freqs.enumerated() {
                let start = Double(idx) * 0.08
                if t >= start {
                    let localT = (t - start) / max(0.01, 1.0 - start)
                    let env = (1.0 - localT)
                    sum += sin(2.0 * Double.pi * freq * Double(i) / sampleRate) * env
                }
            }
            channel[i] = Float(sum / Double(max(1, freqs.count))) * volume
        }
        return buffer
    }

    func play(_ kind: SoundKind) {
        guard soundEnabled, isEngineReady, let buffer = bufferCache[kind] else { return }
        if !engine.isRunning {
            try? engine.start()
        }
        playerNode.scheduleBuffer(buffer, at: nil, options: [], completionHandler: nil)
        if !playerNode.isPlaying {
            playerNode.play()
        }
    }

    func hapticLight() {
        guard hapticsEnabled else { return }
        lightImpact.impactOccurred()
    }

    func hapticMedium() {
        guard hapticsEnabled else { return }
        mediumImpact.impactOccurred()
    }

    func hapticHeavy() {
        guard hapticsEnabled else { return }
        heavyImpact.impactOccurred()
    }

    func hapticSuccess() {
        guard hapticsEnabled else { return }
        notification.notificationOccurred(.success)
    }

    func hapticWarning() {
        guard hapticsEnabled else { return }
        notification.notificationOccurred(.warning)
    }
}
