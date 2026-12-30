import Metal
import OpaliaCore
import simd
import SwiftUI

/// Canlı döküm sahnesi: küre, havadaki şişe, akan sıvı, parıltılar ve kayıt uçuşu.
/// Ne kaydedileceğine karar vermez; olan biteni `events` ile bildirir.
@MainActor
final class PourScene {
    enum Event { case pourStarted, pouring(held: Double), pourEnded(isDrop: Bool), landed, flightLanded, flightEnded }

    var layout = StageLayout()
    var session: PourSession { didSet { stream = nil } }
    var texture = OrbTexture.glass
    var isCalm = false
    /// Parmağın camdaki canlılığı; küre okşandıkça hafifçe ışıldar.
    var touch = StirTouch()
    var events: (Event) -> Void = { _ in }

    private let motion: MotionSensing
    private let orbPainter = OrbPainter(buffering: 3)
    private let flightPainter = OrbPainter()
    private var center = SIMD2<Double>(), radius = 0.0
    private var opening = 1.0, glow = 0.0, clock = 0.0
    private var bottle: Airborne?
    private var stream: Stream?
    private var sparks: [Spark] = []
    private var flight: Flight?

    private static let unit = 46.0 // havadaki şişenin birim boyu, nokta

    init(session: PourSession, motion: MotionSensing) {
        self.session = session
        self.motion = motion
    }

    var isBusy: Bool { bottle != nil || flight != nil }
    /// Hareket varken ekranın en yüksek hızı istenir.
    var isActive: Bool { isBusy || stream != nil || session.isStirring || session.isFlowing || !sparks.isEmpty }

    /// Döküm sırasında şişe ağzının yüksekliği.
    private var mouthY: Double { center.y - radius - 30 }

    // MARK: Şişe

    private struct Airborne {
        let potion: Potion
        let home: SIMD4<Double> // x, y, açı, ölçek
        var pose: SIMD4<Double>
        var velocity = SIMD4<Double>()
        var age = 0.0, held = 0.0, slosh = 0.3
        var isPouring = false, isReleased = false, isReturning = false
    }

    private struct Stream {
        var colorIndex: Int
        var width = 0.012, top: Double, bottom: Double
        var speed = 0.0, fall = 3.0
        var isEnding = false
    }

    func lift(_ potion: Potion, from frame: CGRect) {
        guard bottle == nil else { return }
        let scale = Double(frame.width) / Double(BottleFrame.shelfHalf.x * 2) / Self.unit
        let home = SIMD4<Double>(Double(frame.midX), Double(frame.midY), 0, scale)
        bottle = Airborne(potion: potion, home: home, pose: home)
    }

    func release() { bottle?.isReleased = true }

    /// Rafa dönen şişe yeni dokunuşu bekletmez.
    func finishReturn() {
        guard bottle?.isReturning == true else { return }
        bottle = nil
        events(.landed)
    }

    private func advanceBottle(_ dt: Double) {
        guard var b = bottle else { return }
        b.age += dt
        let angle = 1.92 + (b.isPouring ? min(0.26, b.held * 0.16) + sin(clock * 9) * 0.02 : 0), arm = 0.77 * Self.unit
        let mouth = mouthY
        // Şişenin ağzı hep döküm halkasının üstünde kalır.
        let target: SIMD4<Double> = b.isReturning ? b.home : SIMD4(center.x - sin(angle) * arm - 4, mouth + cos(angle) * arm, angle, 1)
        let stiffness = b.isReturning ? 210.0 : 330.0, damping = b.isReturning ? 17.0 : 31.0
        for _ in 0..<3 {
            b.velocity += ((target - b.pose) * stiffness - b.velocity * damping) * (dt / 3)
            b.pose += b.velocity * (dt / 3)
        }
        b.slosh += (min(1, abs(b.velocity.z) * 0.14 + 0.18) - b.slosh) * min(1, dt * 7)

        if !b.isPouring, !b.isReturning, b.age > 0.21 {
            b.isPouring = true
            session.begin(potionID: b.potion.id, name: b.potion.name, color: b.potion.color)
            let top = (center.y - mouth) / radius - 0.03
            stream = Stream(colorIndex: session.activeIndex ?? 0, top: top, bottom: top)
            bottle = b
            events(.pourStarted)
        }
        if b.isPouring {
            b.held += dt
            events(.pouring(held: b.held))
            if b.isReleased, b.held > 0.15 {
                b.isPouring = false
                b.isReturning = true
                b.age = 0
                session.end()
                stream?.isEnding = true
                events(.pourEnded(isDrop: b.held < 0.25))
            }
        }
        bottle = b
        if b.isReturning, b.age > 0.42 { finishReturn() }
    }

    private func advanceStream(_ dt: Double) {
        guard var s = stream else { return }
        s.speed += dt * 34
        if s.bottom > -1.3 { s.bottom -= (4 + s.speed) * dt }
        if s.isEnding {
            s.fall += dt * 30
            s.top -= s.fall * dt
            stream = s.top < session.surface ? nil : s
        } else {
            s.width += (0.030 + 0.034 * min(1, session.holdTime / 1.9) - s.width) * min(1, dt * 9)
            stream = s
            if Bool.random(), session.portions.indices.contains(s.colorIndex) {
                let point = SIMD2(center.x + .random(in: -6...6), mouthY + .random(in: 8...32))
                emit(1, at: point, color: session.portions[s.colorIndex].color, speed: 14)
            }
        }
    }

    // MARK: Karıştırma

    /// Ekran noktasını küre birimine çevirir.
    func orbPoint(_ point: CGPoint) -> SIMD2<Float> {
        guard radius > 0 else { return SIMD2() }
        return SIMD2(Float((Double(point.x) - center.x) / radius), Float((center.y - Double(point.y)) / radius))
    }

    func shimmer(at point: CGPoint) {
        if Double.random(in: 0...1) < 0.3 { emit(1, at: SIMD2(Double(point.x), Double(point.y)), color: HexColor(0xFFFFFF), speed: 10) }
    }

    // MARK: Parıltı

    private struct Spark {
        var position: SIMD2<Double>, velocity: SIMD2<Double>
        let color: SIMD3<Float>, radius: Double
        var life = 1.0
    }

    func emit(_ count: Int, at point: SIMD2<Double>, color: HexColor, speed: Double) {
        guard !isCalm else { return }
        for _ in 0..<count {
            let angle = Double.random(in: 0...(2 * .pi)), v = speed * .random(in: 0.4...1.4)
            sparks.append(Spark(position: point, velocity: SIMD2(cos(angle), sin(angle)) * v, color: color.rgb, radius: .random(in: 0.8...2.4)))
        }
        if sparks.count > 260 { sparks.removeFirst(sparks.count - 260) }
    }

    private func advanceSparks(_ dt: Double) {
        for i in sparks.indices {
            sparks[i].life -= dt * 1.5
            sparks[i].position += sparks[i].velocity * dt
            sparks[i].velocity.y += 26 * dt
        }
        sparks.removeAll { $0.life <= 0 }
    }

    /// Bir cevap ya da başarı: küre bir an ışıldar, etrafa altın toz saçılır.
    func celebrate() {
        glow = 1
        emit(22, at: center, color: HexColor(0xFFDF8E), speed: 150)
    }

    // MARK: Kayıt uçuşu

    private struct Flight {
        let from: SIMD2<Double>, to: SIMD2<Double>
        let startRadius: Double, endRadius: Double, duration: Double
        var progress = 0.0
        var hasLanded = false
    }

    /// Küre büyüyüp ışıldar, kavisli bir yolla haftalık şeridin üstüne yükselir ve yerine düşer.
    func flyOrb(to slot: CGRect) {
        glow = 1
        emit(24, at: center, color: HexColor(0xFFDF8E), speed: 170)
        flight = Flight(from: center, to: SIMD2(Double(slot.midX), Double(slot.midY)), startRadius: radius, endRadius: Double(slot.width) / 2, duration: isCalm ? 0.05 : 1.65)
    }

    /// Uçuşun evreleri: kabarma, şeridin üstüne yükselme, düşme ve sekme.
    private enum FlightPhase { static let rise = 0.18, fall = 0.68, landing = 0.80 }

    private func flightPose(_ f: Flight) -> (point: SIMD2<Double>, radius: Double) {
        let t = min(1, f.progress), rise = FlightPhase.rise, fall = FlightPhase.fall, landing = FlightPhase.landing
        let swell = t < rise ? 1 + 0.09 * sin(t / rise * .pi) : 1
        let linear = min(1, max(0, (t - rise) / (fall - rise))), e = linear * linear * (3 - 2 * linear)
        let hover = f.to - SIMD2(0, 38)
        let bend = SIMD2(f.from.x + (f.to.x > f.from.x ? -110 : 110), (f.from.y + f.to.y) / 2 - 20)
        var point = f.from * ((1 - e) * (1 - e)) + bend * (2 * (1 - e) * e) + hover * (e * e)
        if t > landing {
            let k = (t - landing) / (1 - landing)
            let bounce: Double = 9 * abs(sin(k * 2 * Double.pi)) * (1 - k) * (1 - k)
            point = f.to - SIMD2(0, bounce)
        } else if t > fall {
            let k = (t - fall) / (landing - fall)
            point = hover + SIMD2(0, 38 * k * k)
        }
        return (point, (f.startRadius * (1 - e) + f.endRadius * e) * swell)
    }

    private func advanceFlight(_ dt: Double) {
        guard var f = flight else { return }
        f.progress += dt / f.duration
        let pose = flightPose(f)
        if f.progress > FlightPhase.rise, f.progress < FlightPhase.fall {
            emit(2, at: pose.point + SIMD2(.random(in: -0.5...0.5), .random(in: -0.5...0.5)) * pose.radius, color: HexColor(0xFFDF8E), speed: 22)
        }
        let isLanding = f.progress >= FlightPhase.landing && !f.hasLanded
        if isLanding { f.hasLanded = true }
        flight = f.progress >= 1 ? nil : f
        if isLanding {
            emit(12, at: f.to + SIMD2(0, f.endRadius * 0.8), color: HexColor(0xFFDF8E), speed: 60)
            events(.flightLanded)
        }
        if f.progress >= 1 { events(.flightEnded) }
    }

    // MARK: Kare

    func render(_ canvas: CanvasFrame, _ encoder: MTLRenderCommandEncoder) {
        let dt = canvas.dt, target = layout.orb
        guard target.radius > 0 else { return }
        clock = canvas.time
        // İlk karede doğrudan yerine oturur, sonra yumuşakça izler.
        let ease = radius == 0 || isCalm ? 1 : 1 - exp(-dt * 8)
        center += (SIMD2(Double(target.center.x), Double(target.center.y)) - center) * ease
        radius += (Double(target.radius) - radius) * ease
        opening += ((layout.isResting ? 0 : 1) - opening) * (1 - exp(-dt * 8))
        glow *= exp(-dt * 2.2)
        touch.advance(by: dt)

        advanceBottle(dt)
        advanceStream(dt)
        session.advance(by: dt, clock: clock)
        advanceFlight(dt)
        advanceSparks(dt)

        let scale = canvas.scale, tilt = isCalm ? SIMD2<Float>() : motion.tilt

        var frame = OrbFrame(colors: session.portions.map(\.color), texture: texture, level: Float(session.level))
        frame.time = isCalm ? 0 : Float(clock.truncatingRemainder(dividingBy: 3600))
        frame.slosh = isCalm ? 0 : Float(session.slosh)
        frame.opening = Float(opening)
        frame.glow = Float(max(glow, touch.energy * 0.45))
        frame.tilt = tilt
        frame.plume = session.plume
        frame.stream = stream.map { OrbFrame.Stream(colorIndex: $0.colorIndex, width: Float($0.width), top: Float($0.top), bottom: Float($0.bottom)) }
        orbPainter.draw(frame, field: session.field, center: center * scale, radius: radius * scale, reach: 1.5, in: encoder)

        if let flight, flight.progress > FlightPhase.rise {
            let pose = flightPose(flight)
            let copy = OrbFrame(colors: frame.colors, texture: texture, time: frame.time)
            flightPainter.draw(copy, field: session.field, center: pose.point * scale, radius: pose.radius * scale, in: encoder)
        }
        if let b = bottle {
            let half = SIMD2<Float>(repeating: 1.32)
            BottleFrame(color: b.potion.color, shape: b.potion.shape, angle: Float(b.pose.z), isCorked: b.age < 0.05 && !b.isReturning && !b.isPouring,
                        time: frame.time, slosh: isCalm ? 0 : Float(b.slosh), tilt: tilt, samples: scale >= 3 ? 1 : 2)
                .draw(center: SIMD2(b.pose.x, b.pose.y) * scale, half: half, unit: Self.unit * b.pose.w * scale, in: encoder)
        }
        drawSparks(canvas, encoder)
    }

    private func drawSparks(_ canvas: CanvasFrame, _ encoder: MTLRenderCommandEncoder) {
        guard !sparks.isEmpty else { return }
        canvas.resetViewport(encoder)
        RenderEngine.shared.use(.spark, in: encoder)
        var viewport = canvas.viewport
        // setVertexBytes en çok 4 KB alır.
        let limit = 4096 / MemoryLayout<SparkInstance>.stride
        for start in stride(from: 0, to: sparks.count, by: limit) {
            let batch = sparks[start..<min(sparks.count, start + limit)].map {
                SparkInstance(position: SIMD2<Float>($0.position), radius: Float($0.radius * (0.5 + $0.life * 0.7)), opacity: Float($0.life), color: $0.color)
            }
            encoder.setVertexBytes(batch, length: MemoryLayout<SparkInstance>.stride * batch.count, index: 0)
            encoder.setVertexBytes(&viewport, length: MemoryLayout<SIMD2<Float>>.stride, index: 1)
            encoder.drawPrimitives(type: .triangleStrip, vertexStart: 0, vertexCount: 4, instanceCount: batch.count)
        }
    }
}
