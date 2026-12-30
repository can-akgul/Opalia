import OpaliaCore
import SwiftUI

struct TodayView: View {
    @Bindable var model: TodayViewModel
    let onboarding: OnboardingViewModel
    let router: AppRouter
    let recap: RecapViewModel
    let isPaired: Bool
    let partnerIsWaiting: Bool

    @State private var stageArea = CGRect.zero
    @State private var todaySlot = CGRect.zero
    @State private var bottleFrames: [String: CGRect] = [:]
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var layout: StageLayout {
        var panelTop: CGFloat?
        if router.panel == .day(model.day) { panelTop = router.panelTop }
        return StageLayout(area: stageArea, isResting: model.phase != .pouring, panelTop: panelTop, welcomeHeight: onboarding.isAsking ? UIScreen.main.bounds.height : nil)
    }

    /// İlk açılışta üst satırlar soruların ve anlatımın altında kalmaz.
    private var hidesTop: Bool { onboarding.isAsking || (onboarding.isGuiding && model.phase == .pouring) }
    /// Karıştırma ve kaydetme anlatılırken göz rafa değil küreye gitsin.
    private var dimsShelf: Bool { onboarding.step == .stir || onboarding.step == .save }

    var body: some View {
        ZStack(alignment: .topLeading) {
            OrbGlow(mix: model.mix, orb: layout.orb)
            VStack(spacing: 0) {
                header.opacity(hidesTop ? 0 : 1).accessibilityHidden(hidesTop)
                WeekStrip(days: model.week, today: model.day, record: model.record(for:)) { router.open($0) } onTodayFrame: { todaySlot = $0 }
                    .padding(.top, 14)
                    .opacity(hidesTop ? 0 : model.phase == .pouring ? 0.25 : 1)
                    .allowsHitTesting(model.phase != .pouring)
                    .accessibilityHidden(hidesTop)
                if model.phase != .pouring, let offer = recap.offer {
                    RecapBanner(offer: offer) {
                        router.summary = offer
                        recap.finish()
                    } onDismiss: { withAnimation(.spring(duration: 0.35)) { recap.finish() } }
                        .id(offer.id) // yeni öneri yeni banddır; erişilebilirlik kaydı bayatlamaz
                        .padding(.horizontal, 16)
                        .padding(.top, 16)
                        .transition(.move(edge: .top).combined(with: .opacity))
                }
                stage
                if model.phase == .pouring {
                    PourShelf(model: model, frames: $bottleFrames, showsHint: !onboarding.isGuiding).opacity(dimsShelf ? 0.38 : 1).transition(.move(edge: .bottom).combined(with: .opacity))
                }
                Color.clear.frame(height: 84)
            }
            stirSurface
            caption
        }
        .overlay { canvas }
        .overlay(alignment: .bottom) { actions }
        .overlay {
            if onboarding.isGuiding { GuideOverlay(model: onboarding, today: model, orb: layout.orb, bottles: bottleFrames, todaySlot: todaySlot) }
        }
        .onAppear { model.appear() }
        .onDisappear { model.disappear() }
        .ignoresSafeArea(.keyboard)
    }

    // MARK: Üst

    private var header: some View {
        HStack(alignment: .top, spacing: 14) {
            VStack(alignment: .leading, spacing: 2) {
                Text(model.day.dayAndMonth).font(.rounded(30, .heavy)).foregroundStyle(Color.ink)
                Text(model.day.weekdayName).font(.rounded(15)).foregroundStyle(Color.muted)
            }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)
            Spacer()
            if isPaired {
                Button { router.tab = .profile } label: {
                    HStack(spacing: -7) {
                        ColorBead(color: Color(Emotion.love.color), size: 18)
                        ColorBead(color: Color(Emotion.focus.color), size: 18)
                    }
                    .overlay(alignment: .topTrailing) { if partnerIsWaiting { Circle().fill(Color.gold).frame(width: 8, height: 8).offset(x: 4, y: -3) } }
                    .frame(width: 44, height: 40)
                }
                .buttonStyle(PressScaleStyle())
                .accessibilityLabel(Text("Eşleşme"))
            }
            HStack(spacing: 5) {
                Image(systemName: "flame.fill").foregroundStyle(LinearGradient(colors: [.gold, Color(HexColor(0xFF8A1F))], startPoint: .top, endPoint: .bottom))
                Text("\(model.streak)").contentTransition(.numericText())
            }
            .font(.rounded(20, .heavy))
            .foregroundStyle(Color.ink)
            .frame(height: 40)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text("\(model.streak) gün seri"))
        }
        .padding(.horizontal, 22)
        .padding(.top, 8)
        .disabled(model.phase == .pouring)
    }

    // MARK: Sahne

    private var stage: some View {
        Color.clear
            .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { stageArea = $0 }
    }

    private var canvas: some View {
        // Yerleşim çizimle birlikte verilir; aynı karede iki kez değişse de küre son halini görür.
        let layout = layout
        return MetalCanvas(isPaused: router.summary != nil, framesPerSecond: model.isActive ? 120 : 60) { frame, encoder in
            model.scene.layout = layout
            model.render(frame, encoder)
        }
            .ignoresSafeArea()
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }

    /// Küreye dokunma: dökerken karıştırır, boş günde rafı, dolu günde paneli açar.
    private var stirSurface: some View {
        let orb = layout.orb
        return GlobalPosition(orb.center) {
            Circle().fill(.white.opacity(0.001))
                .frame(width: orb.radius * 2, height: orb.radius * 2)
                .gesture(DragGesture(minimumDistance: 0, coordinateSpace: .global)
                    .onChanged { model.stir(at: $0.location) }
                    .onEnded { value in
                        model.endStir()
                        if model.phase != .pouring, abs(value.translation.width) + abs(value.translation.height) < 12 { router.open(model.day) }
                    })
                .accessibilityElement()
                .accessibilityIdentifier("orb")
                .accessibilityLabel(Text("Günün Küresi"))
                .accessibilityValue(Text(verbatim: zip(model.mix, model.mix.percents).map { "\($0.name) \($1.percentText)" }.joined(separator: ", ")))
                .accessibilityAddTraits(model.phase == .pouring ? [] : .isButton)
                .accessibilityAction { if model.phase != .pouring { router.open(model.day) } }
        }
    }

    private var caption: some View {
        let orb = layout.orb, bottom = orb.center.y + orb.radius
        let y = switch model.phase {
        case .empty: bottom + 72
        case .pouring: stageArea.maxY - 25
        case .done: bottom + 46
        }
        return GlobalPosition(CGPoint(x: stageArea.midX, y: y)) {
            Group {
                if model.phase == .empty {
                    VStack(spacing: 14) {
                        question.font(.rounded(19, .bold))
                        Button { router.open(model.day) } label: { Label("Ekle", systemImage: "plus") }
                            .buttonStyle(QuietButtonStyle())
                            .accessibilityIdentifier("add-orb")
                    }
                } else if model.mix.isEmpty {
                    VStack(spacing: 2) {
                        question.font(.rounded(18, .bold))
                        if model.isFirstOrb, !onboarding.isGuiding { Text("Bir şişeye basılı tut").font(.rounded(14)).foregroundStyle(Color.gold) }
                    }
                } else {
                    MixLegend(mix: model.mix, highlighted: model.activeIndex)
                }
            }
            .foregroundStyle(Color.ink)
            .frame(width: max(0, stageArea.width - 32))
        }
        .opacity(router.panel == nil && !onboarding.isAsking ? 1 : 0)
        .allowsHitTesting(model.phase == .empty)
    }

    private var question: Text {
        if let name = onboarding.givenName { Text("Bugün nasıl hissettin, \(name)?") } else { Text("Bugün nasıl hissettin?") }
    }

    // MARK: Alt

    @ViewBuilder private var actions: some View {
        VStack(spacing: 10) {
            if model.isAskingDiscard {
                Notice(text: "Döktüklerin silinsin mi?") {
                    Button("Hayır") { withAnimation(.spring(duration: 0.3)) { model.isAskingDiscard = false } }
                    Button("Sil") { model.discard() }.foregroundStyle(Color.coralText)
                }
            }
            if model.showsShelfTip, !onboarding.isGuiding {
                Notice(text: "Şişelerin rengi ve adı senin elinde.") {
                    Button("Rafa git") { model.showsShelfTip = false; router.showPotions() }.foregroundStyle(Color.gold)
                    Button("Kapat") { withAnimation(.spring(duration: 0.3)) { model.showsShelfTip = false } }
                }
                .padding(.bottom, 82)
            }
            if model.phase == .pouring {
                HStack(spacing: 10) {
                    RoundButton(icon: "xmark", label: "Dökümden vazgeç", action: model.leave)
                    RoundButton(icon: "arrow.uturn.backward", label: "Son adımı geri al", action: model.undo).disabled(!model.canUndo)
                    Button("Kaydet") { model.save(to: todaySlot) }
                        .buttonStyle(GoldButtonStyle())
                        .disabled(model.mix.isEmpty)
                        .accessibilityIdentifier("save") // halkadan önce: kimlik yalnızca düğmenin olmalı
                        .background { if onboarding.step == .save { PulseRing(shape: Capsule(), reach: 9) } }
                }
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 14)
    }
}

/// İçeriği ekran koordinatındaki bir noktaya ortalar.
struct GlobalPosition<Content: View>: View {
    let point: CGPoint
    let content: Content

    init(_ point: CGPoint, @ViewBuilder content: () -> Content) {
        self.point = point
        self.content = content()
    }

    var body: some View {
        GeometryReader { proxy in
            let origin = proxy.frame(in: .global).origin
            content.position(x: point.x - origin.x, y: point.y - origin.y)
        }
    }
}

private struct Notice<Buttons: View>: View {
    let text: LocalizedStringKey
    @ViewBuilder let buttons: Buttons

    var body: some View {
        HStack(spacing: 2) {
            Text(text).frame(maxWidth: .infinity, alignment: .leading)
            Group { buttons }.font(.rounded(15, .heavy)).padding(.horizontal, 10).frame(minHeight: 46).buttonStyle(.plain)
        }
        .font(.rounded(15))
        .foregroundStyle(Color.ink)
        .padding(.leading, 20)
        .padding(.trailing, 8)
        .padding(.vertical, 4)
        .background(.surface, in: RoundedRectangle(cornerRadius: 27))
        .overlay(RoundedRectangle(cornerRadius: 27).strokeBorder(.white.opacity(0.12)))
        .shadow(color: .black.opacity(0.5), radius: 18, y: 10)
        .transition(.move(edge: .bottom).combined(with: .opacity))
    }
}

/// Kürenin arkasına yayılan ortam ışığı ve altındaki yansıma. Dolu küre baskın üç duygunun rengiyle ışır.
private struct OrbGlow: View {
    let mix: [ColorShare]
    let orb: StageLayout.Orb

    /// Işıkların küre merkezine göre yönü; renkler arkada tek noktada toplanmaz.
    private static let angles = [-2.4, 0.35, 1.75]

    var body: some View {
        let lights = Array(mix.sorted { $0.ratio > $1.ratio }.prefix(Self.angles.count))
        let tint = lights.first.map { Color($0.color) } ?? Color(HexColor(0x8A94A6))
        GlobalPosition(orb.center) {
            ZStack {
                if lights.isEmpty {
                    halo(tint, strength: 0.13, reach: 1.8)
                } else {
                    ForEach(Array(lights.enumerated()), id: \.element.id) { index, share in
                        let angle = Self.angles[index], shift = lights.count > 1 ? orb.radius * 0.42 : 0
                        halo(Color(share.color), strength: 0.15 + 0.28 * share.ratio, reach: 2.1)
                            .offset(x: cos(angle) * shift, y: sin(angle) * shift)
                            .blendMode(.plusLighter)
                            .transition(.opacity)
                    }
                }
                Ellipse().fill(RadialGradient(colors: [tint.opacity(0.42), .clear], center: .center, startRadius: 0, endRadius: orb.radius * 0.65))
                    .frame(width: orb.radius * 1.3, height: orb.radius * 1.3)
                    .scaleEffect(y: 0.13)
                    .offset(y: orb.radius * 1.12)
            }
        }
        .animation(.spring(duration: 0.5), value: orb)
        .animation(.easeInOut(duration: 0.6), value: mix)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func halo(_ color: Color, strength: Double, reach: CGFloat) -> some View {
        let radius = orb.radius * reach
        let stops = [Gradient.Stop(color: color.opacity(strength), location: 0), .init(color: color.opacity(strength * 0.38), location: 0.45), .init(color: color.opacity(0), location: 1)]
        return Circle().fill(RadialGradient(stops: stops, center: .center, startRadius: 0, endRadius: radius)).frame(width: radius * 2, height: radius * 2)
    }
}
