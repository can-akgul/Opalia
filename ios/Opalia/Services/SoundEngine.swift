import AVFoundation
import OpaliaCore

enum SoundEffect {
    case pop, drop, chime, rustle
    case clink(volume: Float = 0.12, pitch: Double = 2100)
}

@MainActor
protocol SoundPlaying: AnyObject {
    var isEnabled: Bool { get set }
    var playingAmbience: Ambience? { get }
    func play(_ effect: SoundEffect)
    func startPour()
    func updatePour(level: Double)
    func stopPour()
    func toggle(_ ambience: Ambience)
    func stopAmbience()
}

/// Tüm sesler anlık sentezlenir; ses dosyası yoktur. Telefon sessizdeyse çalmaz.
@MainActor @Observable
final class SoundEngine: SoundPlaying {
    var isEnabled = true { didSet { if !isEnabled { stopPour(); stopAmbience() } } }
    private(set) var playingAmbience: Ambience?

    @ObservationIgnored private let engine = AVAudioEngine()
    @ObservationIgnored private var voices: [AVAudioPlayerNode] = []
    @ObservationIgnored private var nextVoice = 0
    @ObservationIgnored private let pourVoice = AVAudioPlayerNode()
    @ObservationIgnored private let pourFilter = AVAudioUnitEQ(numberOfBands: 1)
    @ObservationIgnored private let ambienceVoice = AVAudioPlayerNode()
    @ObservationIgnored private var ambienceTask: Task<Void, Never>?
    @ObservationIgnored private var lastBubble = ContinuousClock.now
    @ObservationIgnored private var isPouring = false
    @ObservationIgnored private var isPrepared = false
    @ObservationIgnored private let format = AVAudioFormat(standardFormatWithSampleRate: 44_100, channels: 1)!
    @ObservationIgnored private var pourLoop: AVAudioPCMBuffer?

    // MARK: Kurulum

    private func prepare() -> Bool {
        guard isEnabled else { return false }
        if !isPrepared {
            try? AVAudioSession.sharedInstance().setCategory(.ambient, options: .mixWithOthers)
            voices = (0..<8).map { _ in AVAudioPlayerNode() }
            for node in voices + [ambienceVoice] {
                engine.attach(node)
                engine.connect(node, to: engine.mainMixerNode, format: format)
            }
            engine.attach(pourVoice)
            engine.attach(pourFilter)
            let band = pourFilter.bands[0]
            band.filterType = .bandPass
            band.bandwidth = 1
            band.frequency = 520
            band.bypass = false
            engine.connect(pourVoice, to: pourFilter, format: format)
            engine.connect(pourFilter, to: engine.mainMixerNode, format: format)
            engine.mainMixerNode.outputVolume = 0.6
            pourLoop = Self.pourNoise(format)
            isPrepared = true
        }
        if !engine.isRunning {
            do { try engine.start() } catch { return false }
        }
        return true
    }

    private func buffer(seconds: Double, _ sample: (Double) -> Double) -> AVAudioPCMBuffer {
        let rate = format.sampleRate, count = Int(rate * seconds)
        let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(count))!
        buffer.frameLength = AVAudioFrameCount(count)
        let out = buffer.floatChannelData![0]
        for i in 0..<count { out[i] = Float(sample(Double(i) / rate)) }
        return buffer
    }

    private static func pourNoise(_ format: AVAudioFormat) -> AVAudioPCMBuffer {
        let count = Int(format.sampleRate * 2), buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(count))!
        buffer.frameLength = AVAudioFrameCount(count)
        var low: Float = 0
        for i in 0..<count {
            low = low * 0.93 + Float.random(in: -1...1) * 0.07
            buffer.floatChannelData![0][i] = low * 3
        }
        return buffer
    }

    // MARK: Efektler

    private struct Tone {
        var pitch: Double, volume: Double, decay: Double
        var start = 0.0
        /// Doluysa ses bu perdeye kayar.
        var glide: Double?
    }

    func play(_ effect: SoundEffect) {
        guard prepare() else { return }
        switch effect {
        case .pop: play([Tone(pitch: 320, volume: 0.22, decay: 0.09, glide: 720)])
        case .drop: play([Tone(pitch: 480, volume: 0.16, decay: 0.12, glide: 1150)])
        case let .clink(volume, pitch):
            let v = Double(volume)
            play([Tone(pitch: pitch, volume: v, decay: 0.35), Tone(pitch: pitch * 1.52, volume: v * 0.5, decay: 0.22), Tone(pitch: pitch * 2.31, volume: v * 0.3, decay: 0.12)])
        case .chime:
            play([523.25, 659.25, 783.99, 1046.5].enumerated().flatMap { i, pitch in
                [Tone(pitch: pitch, volume: 0.11, decay: 1.3, start: Double(i) * 0.09), Tone(pitch: pitch * 2, volume: 0.03, decay: 0.7, start: Double(i) * 0.09)]
            })
        case .rustle:
            schedule(buffer(seconds: 0.45) { t in
                let k = t / 0.45
                return Double.random(in: -1...1) * pow(sin(.pi * k), 1.5) * (0.5 + 0.5 * sin(k * 60 + sin(k * 23) * 4)) * 0.07
            })
        }
    }

    private func play(_ tones: [Tone]) {
        let length = tones.map { $0.start + $0.decay }.max() ?? 0
        schedule(buffer(seconds: length + 0.02) { time in
            tones.reduce(0) { sum, tone in
                let t = time - tone.start
                guard t >= 0, t < tone.decay else { return sum }
                let envelope = min(1, t / 0.004) * pow(0.0001 / tone.volume, t / tone.decay)
                var phase = tone.pitch * t
                if let end = tone.glide {
                    let rate = log(end / tone.pitch) / tone.decay
                    phase = tone.pitch * (exp(rate * t) - 1) / rate
                }
                return sum + sin(2 * .pi * phase) * envelope * tone.volume
            }
        })
    }

    private func schedule(_ buffer: AVAudioPCMBuffer) {
        let voice = voices[nextVoice]
        nextVoice = (nextVoice + 1) % voices.count
        voice.stop()
        voice.scheduleBuffer(buffer)
        voice.play()
    }

    // MARK: Döküm

    func startPour() {
        guard prepare(), !isPouring, let pourLoop else { return }
        isPouring = true
        pourVoice.volume = 0.55
        pourVoice.scheduleBuffer(pourLoop, at: nil, options: .loops)
        pourVoice.play()
    }

    func updatePour(level: Double) {
        guard isPouring else { return }
        pourFilter.bands[0].frequency = Float(420 + level * 950)
        if lastBubble.duration(to: .now) > .milliseconds(Int.random(in: 50...160)) {
            lastBubble = .now
            let pitch = 260 + level * 520 + .random(in: 0...260)
            play([Tone(pitch: pitch, volume: 0.10, decay: 0.07, glide: pitch * 1.6)])
        }
    }

    func stopPour() {
        guard isPouring else { return }
        isPouring = false
        pourVoice.stop()
    }

    // MARK: Ortam sesi

    func toggle(_ ambience: Ambience) {
        let wasPlaying = playingAmbience == ambience
        stopAmbience()
        guard !wasPlaying, prepare() else { return }
        playingAmbience = ambience
        let rate = format.sampleRate
        ambienceTask = Task {
            let samples = await Task.detached(priority: .userInitiated) { AmbienceSynth.loop(ambience, sampleRate: rate) }.value
            if !Task.isCancelled { loop(samples) }
        }
    }

    private func loop(_ samples: [Float]) {
        let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(samples.count))!
        buffer.frameLength = AVAudioFrameCount(samples.count)
        samples.withUnsafeBufferPointer { buffer.floatChannelData![0].update(from: $0.baseAddress!, count: samples.count) }
        ambienceVoice.scheduleBuffer(buffer, at: nil, options: .loops)
        ambienceVoice.play()
    }

    func stopAmbience() {
        ambienceTask?.cancel()
        if playingAmbience != nil { ambienceVoice.stop() }
        playingAmbience = nil
    }
}
