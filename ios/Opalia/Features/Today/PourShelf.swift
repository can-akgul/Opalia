import OpaliaCore
import SwiftUI

/// Döküm rafı: üstte iyi gelen, altta zorlayan duygular. Her sıra kendi başına yana kayar; basılı tutmak döker.
struct PourShelf: View {
    let model: TodayViewModel
    @Binding var frames: [String: CGRect]
    /// İlk karede de doğru olmalı; yoksa raf açılırken boy değiştirir.
    @State private var width = UIScreen.main.bounds.width

    var body: some View {
        VStack(spacing: 2) {
            ForEach(ShelfRow.allCases, id: \.self) { row in
                let potions = model.potions(in: row)
                if !potions.isEmpty { SlidingTier(model: model, row: row, potions: potions, size: TierSize(width: width, count: potions.count), frames: $frames) }
            }
        }
        .frame(maxWidth: .infinity)
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
    }
}

/// Bir sıranın ölçüleri. Dört buçuk şişe sığar: yarım kalan, rafın kaydığını söyler.
private struct TierSize: Equatable {
    static let margin: CGFloat = 12, inset: CGFloat = 12

    let width: CGFloat
    let count: Int
    let slot: CGFloat
    let bottle: CGFloat

    init(width: CGFloat, count: Int) {
        self.width = width
        self.count = count
        let room = width - 2 * (Self.margin + Self.inset)
        slot = max((width - 24) / 4.5, room / CGFloat(max(1, count)))
        bottle = UIScreen.main.bounds.height < 700 ? 44 : 54
    }

    var board: CGFloat { CGFloat(count) * slot + 2 * Self.inset }
    var limit: CGFloat { board + 2 * Self.margin - width }
    var bottleHeight: CGFloat { BottleImage.height(for: bottle) }

    /// Şişenin orta çizgisi, ekranın solundan.
    func x(_ index: Int, offset: CGFloat) -> CGFloat { Self.margin + Self.inset + (CGFloat(index) + 0.5) * slot - offset }

    /// Kenara yaklaşan şişe küçülerek karanlığa çekilir.
    func scale(_ index: Int, offset: CGFloat) -> CGFloat {
        let x = x(index, offset: offset), t = min(1, max(0, (min(x, width - x) + 6) / 62))
        return 0.86 + 0.14 * t * t * (3 - 2 * t)
    }

    func index(at x: CGFloat, offset: CGFloat) -> Int? {
        let index = Int(((x + offset - Self.margin - Self.inset) / slot).rounded(.down))
        return (0..<count).contains(index) ? index : nil
    }
}

/// Kaymanın durumu. Raf hareket ederken şişeler canlı, dururken hazır görüntüden çizilir.
@MainActor @Observable
private final class TierMotion {
    private(set) var offset: CGFloat = 0
    /// Canlı tuval çalışıyor.
    private(set) var isRunning = false
    /// Şişeleri canlı tuval gösteriyor.
    private(set) var isLive = false

    @ObservationIgnored private(set) var slide = ShelfSlide()
    @ObservationIgnored private var liveFrames = 0, calmFrames = 0

    func configure(_ size: TierSize) {
        slide.configure(count: size.count, limit: Double(size.limit))
        offset = CGFloat(slide.offset)
    }

    func grab() {
        slide.grab()
        isRunning = true
        calmFrames = 0
    }

    func drag(_ value: DragGesture.Value, from start: CGFloat) { slide.drag(Double(value.location.x - start), velocity: Double(value.velocity.width)) }
    func release(velocity: CGFloat) { slide.release(velocity: Double(velocity)) }

    func jump(to offset: CGFloat) {
        slide.jump(to: Double(offset))
        self.offset = CGFloat(slide.offset)
    }

    /// Canlı çizim ile hazır görüntü değişirken iki kare üst üste biner; şişe hiç kaybolmaz.
    func render(_ frame: CanvasFrame, draw: (ShelfSlide) -> Void) {
        slide.advance(by: frame.dt)
        if offset != CGFloat(slide.offset) { offset = CGFloat(slide.offset) }
        if slide.isCalm {
            calmFrames += 1
            liveFrames = 0
            if isLive { isLive = false }
            if calmFrames < 3 { draw(slide) } else { isRunning = false }
        } else {
            calmFrames = 0
            liveFrames += 1
            draw(slide)
            if liveFrames == 2 { isLive = true }
        }
    }
}

private struct SlidingTier: View {
    let model: TodayViewModel
    let row: ShelfRow
    let potions: [Potion]
    let size: TierSize
    @Binding var frames: [String: CGRect]

    @State private var motion = TierMotion()
    @State private var touch: Touch?
    @State private var origin = CGPoint.zero
    @State private var breathes = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// Parmağın ne yapmak istediği: yana giderse kaydırır, yerinde durursa döker.
    private struct Touch {
        enum Intent { case unknown, slide(from: CGFloat), pour }

        var intent = Intent.unknown
        let potion: Potion?
        let hold: Task<Void, Never>
    }

    private static let holdDelay = 0.12, slop: CGFloat = 8, ebony = Color(red: 0.55, green: 0.54, blue: 0.62)
    /// Eğilen şişe taşmasın diye tuvalin çevresindeki pay.
    private static let bleed: CGFloat = 18

    var body: some View {
        ShelfTier(items: potions, columns: potions.count, bottleWidth: size.bottle, inset: TierSize.inset, wood: row == .upper ? .white : Self.ebony, title: \.name,
                  glow: { model.airbornePotion == $0.id ? nil : Color($0.color) }) { bottle($0) }
            .frame(width: size.board)
            .overlay(alignment: .top) { liveBottles }
            .offset(x: TierSize.margin - motion.offset)
            .frame(width: size.width, alignment: .leading)
            .mask { edges }
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 0, coordinateSpace: .global).onChanged(moved).onEnded(ended))
            .onGeometryChange(for: CGPoint.self) { $0.frame(in: .global).origin } action: { origin = $0 }
            .onChange(of: origin) { publishFrames() }
            .onChange(of: size, initial: true) { motion.configure(size); publishFrames() }
            .onChange(of: potions) { publishFrames() }
            .onChange(of: motion.isRunning) { if !motion.isRunning { publishFrames() } }
            .onChange(of: Int(motion.offset / size.slot)) { if motion.isRunning { model.brushShelf() } }
            .onDisappear { cancelTouch() }
    }

    private var edges: some View {
        let reach = 34 / max(1, size.width)
        return LinearGradient(stops: [.init(color: .black.opacity(0.25), location: 0), .init(color: .black, location: reach),
                                      .init(color: .black, location: 1 - reach), .init(color: .black.opacity(0.25), location: 1)], startPoint: .leading, endPoint: .trailing)
            .padding(.vertical, -30)
    }

    // MARK: Şişeler

    private func bottle(_ potion: Potion) -> some View {
        let index = potions.firstIndex(of: potion) ?? 0, isHint = model.isFirstOrb && row == .upper && index == 0
        return BottleImage(color: potion.color, shape: potion.shape, width: size.bottle)
            .scaleEffect(isHint && breathes ? 1.07 : 1, anchor: .bottom)
            .scaleEffect(size.scale(index, offset: motion.offset), anchor: .bottom)
            .opacity(motion.isLive || model.airbornePotion == potion.id ? 0 : 1)
            .modifier(Shake(count: model.refusal.potion == potion.id ? model.refusal.count : 0))
            .frame(maxWidth: .infinity)
            .onAppear { if isHint { withAnimation(.easeInOut(duration: 1.1).repeatForever()) { breathes = true } } }
            .accessibilityElement()
            .accessibilityIdentifier("bottle-\(potion.id)")
            .accessibilityLabel(Text("\(potion.name) dök"))
            .accessibilityAddTraits(.isButton)
            .accessibilityAction {
                reveal(index)
                model.pourOnce(potion, from: frame(index))
            }
    }

    /// Kayarken şişeleri canlı çizer. Rafla birlikte kaydığı için etiketlerden kopmaz.
    private var liveBottles: some View {
        let size = size, potions = potions, hidden = model.airbornePotion, isStill = reduceMotion, motion = motion
        return MetalCanvas(isPaused: !motion.isRunning, framesPerSecond: 120) { frame, encoder in
            motion.render(frame) { slide in
                for (index, potion) in potions.enumerated() where potion.id != hidden && slide.bottles.indices.contains(index) {
                    let x = size.x(index, offset: CGFloat(slide.offset))
                    guard x > -size.slot, x < size.width + size.slot else { continue }
                    let state = slide.bottles[index], angle = isStill ? 0 : state.angle
                    let unit = Double(size.bottle) / 2 / Double(BottleFrame.shelfHalf.x) * Double(size.scale(index, offset: CGFloat(slide.offset)))
                    let shift = BottleFrame.lean(potion.shape, angle: angle) * unit
                    let center = SIMD2(Double(TierSize.inset + (CGFloat(index) + 0.5) * size.slot + Self.bleed) + shift.x,
                                       Double(size.bottleHeight + Self.bleed) - Double(BottleFrame.shelfHalf.y) * unit + shift.y)
                    BottleFrame(color: potion.color, shape: potion.shape, angle: Float(angle), time: Float(frame.time.truncatingRemainder(dividingBy: 3600)),
                                slosh: isStill ? 0 : Float(state.slosh), samples: 2)
                        .draw(center: center * frame.scale, half: SIMD2(1.02, 1.24), unit: unit * frame.scale, in: encoder)
                }
            }
        }
        .frame(width: size.board + 2 * Self.bleed, height: size.bottleHeight + 2 * Self.bleed)
        .offset(y: -Self.bleed)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    // MARK: Yer

    /// Şişenin ekrandaki yeri; havalanan şişe buradan kalkar ve buraya döner.
    private func frame(_ index: Int) -> CGRect {
        let scale = size.scale(index, offset: motion.offset), width = size.bottle * scale, height = size.bottleHeight * scale
        return CGRect(x: origin.x + size.x(index, offset: motion.offset) - width / 2, y: origin.y + size.bottleHeight - height, width: width, height: height)
    }

    private func publishFrames() {
        guard !motion.isRunning else { return }
        for (index, potion) in potions.enumerated() { frames[potion.id] = frame(index) }
    }

    private func reveal(_ index: Int) {
        let x = size.x(index, offset: motion.offset)
        guard x < size.slot / 2 || x > size.width - size.slot / 2 else { return }
        motion.jump(to: size.x(index, offset: 0) - size.width / 2)
        publishFrames()
    }

    // MARK: Parmak

    private func moved(_ value: DragGesture.Value) {
        guard let current = touch else { return begin(value) }
        switch current.intent {
        case .pour: break
        case let .slide(start): motion.drag(value, from: start)
        case .unknown:
            guard abs(value.translation.width) > Self.slop, model.grabShelf() else { return }
            current.hold.cancel()
            touch?.intent = .slide(from: value.location.x)
            motion.grab()
        }
    }

    private func begin(_ value: DragGesture.Value) {
        let potion = size.index(at: value.startLocation.x - origin.x, offset: motion.offset).map { potions[$0] }
        if motion.isRunning { // kayan raf dokununca durur, dökmez
            motion.grab()
            touch = Touch(intent: .slide(from: value.location.x), potion: nil, hold: Task {})
            return
        }
        touch = Touch(potion: potion, hold: Task { @MainActor in
            try? await Task.sleep(for: .seconds(Self.holdDelay))
            guard !Task.isCancelled, case .unknown = touch?.intent else { return }
            pour()
        })
    }

    private func pour() {
        guard let potion = touch?.potion, let index = potions.firstIndex(of: potion) else { return }
        touch?.intent = .pour
        model.press(potion, from: frame(index))
    }

    private func ended(_ value: DragGesture.Value) {
        guard let current = touch else { return }
        current.hold.cancel()
        switch current.intent {
        case .pour: model.release()
        case .slide: motion.release(velocity: value.velocity.width)
        case .unknown: // kısa dokunuş bir damla bırakır
            pour()
            model.release()
        }
        touch = nil
    }

    private func cancelTouch() {
        guard let current = touch else { return }
        current.hold.cancel()
        if case .pour = current.intent { model.release() }
        touch = nil
    }
}

private struct Shake: ViewModifier {
    var count: Int

    func body(content: Content) -> some View {
        content
            .keyframeAnimator(initialValue: 0.0, trigger: count) { view, offset in
                view.offset(x: offset)
            } keyframes: { _ in
                for offset in [6.0, -5, 4, -2, 0] { LinearKeyframe(offset, duration: 0.06) }
            }
    }
}
