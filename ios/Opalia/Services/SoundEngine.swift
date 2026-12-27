import AVFoundation
import OpaliaCore

enum SoundEffect {
    case pop, drop, chime, rustle
    /// Kürenin koleksiyona oturduğu an.
    case tick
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
    /// Küre okşanırken cam uğultusu ve sıvı hışırtısı.
    func startStir()
    func updateStir(energy: Double)
    func stopStir()
    func toggle(_ ambience: Ambience)
    func stopAmbience()
}

/// Tüm sesler anlık sentezlenir; ses dosyası yoktur. Telefon sessizdeyse çalmaz.
@MainActor @Observable
final class SoundEngine: SoundPlaying {
    var isEnabled = true { didSet { if !isEnabled { stopPour(); stopStir(); stopAmbience() } } }
    private(set) var playingAmbience: Ambience?

    @ObservationIgnored private let engine = AVAudioEngine()
    @ObservationIgnored private var voices: [AVAudioPlayerNode] = []
    @ObservationIgnored private var nextVoice = 0
    @ObservationIgnored private let pourVoice = AVAudioPlayerNode()
    @ObservationIgnored private let pourFilter = AVAudioUnitEQ(numberOfBands: 1)
    @ObservationIgnored private let humVoice = AVAudioPlayerNode()
    @ObservationIgnored private let humPitch = AVAudioUnitVarispeed()
    @ObservationIgnored private let humMixer = AVAudioMixerNode()
    @ObservationIgnored private let washVoice = AVAudioPlayerNode()
    @ObservationIgnored private let washFilter = AVAudioUnitEQ(numberOfBands: 1)
    @ObservationIgnored private let washMixer = AVAudioMixerNode()
    @ObservationIgnored private var stirLoops: (hum: AVAudioPCMBuffer, wash: AVAudioPCMBuffer)?
    @ObservationIgnored private var stirTask: Task<Void, Never>?
    @ObservationIgnored private var isStirring = false
    @ObservationIgnored private var nextGlint = ContinuousClock.now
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
            connectStir()
            engine.mainMixerNode.outputVolume = 0.6
            pourLoop = Self.pourNoise(format)
            isPrepared = true
        }
        if !engine.isRunning {
            do { try engine.start() } catch { return false }
        }
        return true
    }

    private func connectStir() {
        for node in [humVoice, humPitch, humMixer, washVoice, washFilter, washMixer] { engine.attach(node) }
        engine.connect(humVoice, to: humPitch, format: format)
        engine.connect(humPitch, to: humMixer, format: format)
        engine.connect(humMixer, to: engine.mainMixerNode, format: format)
        let low = washFilter.bands[0]
        low.filterType = .lowPass
        low.frequency = 500
        low.bypass = false
        engine.connect(washVoice, to: washFilter, format: format)
        engine.connect(washFilter, to: washMixer, format: format)
        engine.connect(washMixer, to: engine.mainMixerNode, format: format)
        // Döngüler arka planda hazırlanır; ilk dokunuş beklemez.
        let rate = format.sampleRate
        stirTask = Task {
            let (hum, wash) = await Task.detached(priority: .userInitiated) { (GlassSynth.hum(sampleRate: rate), GlassSynth.wash(sampleRate: rate)) }.value
            stirLoops = (buffer(hum), buffer(wash))
            if isStirring { playStirLoops() }
        }
    }

    private func buffer(_ samples: [Float]) -> AVAudioPCMBuffer {
        let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(samples.count))!
        buffer.frameLength = AVAudioFrameCount(samples.count)
        samples.withUnsafeBufferPointer { buffer.floatChannelData![0].update(from: $0.baseAddress!, count: samples.count) }
        return buffer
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
        case .tick:
            // Cama değen sert bir tık ve hemen ardından küçük bir sekme.
            play([Tone(pitch: 3150, volume: 0.20, decay: 0.045), Tone(pitch: 1480, volume: 0.16, decay: 0.16), Tone(pitch: 620, volume: 0.12, decay: 0.07),
                  Tone(pitch: 3300, volume: 0.07, decay: 0.035, start: 0.13), Tone(pitch: 1560, volume: 0.05, decay: 0.10, start: 0.13)])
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

    // MARK: Karıştırma

    func startStir() {
        guard prepare(), !isStirring else { return }
        isStirring = true
        updateStir(energy: 0)
        playStirLoops()
    }

    private func playStirLoops() {
        guard let stirLoops else { return }
        humVoice.scheduleBuffer(stirLoops.hum, at: nil, options: .loops)
        washVoice.scheduleBuffer(stirLoops.wash, at: nil, options: .loops)
        humVoice.play()
        washVoice.play()
    }

    /// Hızlanan parmak camı biraz inceltir, sıvıyı açar.
    func updateStir(energy: Double) {
        guard isStirring else { return }
        humMixer.outputVolume = Float(0.34 * pow(energy, 1.3))
        humPitch.rate = Float(0.94 + 0.14 * energy)
        washMixer.outputVolume = Float(0.8 * energy)
        washFilter.bands[0].frequency = Float(380 + 1500 * energy)
        if energy > 0.22, ContinuousClock.now > nextGlint {
            nextGlint = ContinuousClock.now.advanced(by: .milliseconds(Int.random(in: 260...820)))
            let pitch = [1174.7, 1318.5, 1568, 1760, 2093].randomElement()!
            play([Tone(pitch: pitch, volume: 0.018 + 0.022 * energy, decay: 0.55), Tone(pitch: pitch * 2.76, volume: 0.007, decay: 0.2)])
        }
    }

    func stopStir() {
        guard isStirring else { return }
        isStirring = false
        humVoice.stop()
        washVoice.stop()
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
        ambienceVoice.scheduleBuffer(buffer(samples), at: nil, options: .loops)
        ambienceVoice.play()
    }

    func stopAmbience() {
        ambienceTask?.cancel()
        if playingAmbience != nil { ambienceVoice.stop() }
        playingAmbience = nil
    }
}
