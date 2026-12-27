import OpaliaCore
import SwiftUI

/// İlk kürede ekranın üstündeki kısa anlatım ve hareketi gösteren parmak. Dokunuşları engellemez.
struct GuideOverlay: View {
    let model: OnboardingViewModel
    let today: TodayViewModel
    let orb: StageLayout.Orb
    let bottles: [String: CGRect]
    let todaySlot: CGRect

    var body: some View {
        ZStack {
            if let step = model.step {
                if step == .farewell {
                    GlobalPosition(CGPoint(x: todaySlot.midX, y: todaySlot.midY)) { PulseRing(shape: Circle(), reach: 14).frame(width: 42, height: 42) }.allowsHitTesting(false)
                    farewell.frame(maxHeight: .infinity, alignment: .bottom).padding(.bottom, 96).transition(.move(edge: .bottom).combined(with: .opacity))
                } else if today.phase == .pouring {
                    // Parmak kullanıcı dokununca çekilir.
                    if !today.isActive, let motion = motion(for: step) { PointingHand(motion: motion).id(step).transition(.opacity).allowsHitTesting(false) }
                    if today.airbornePotion == nil {
                        lesson(step).id(step).frame(maxHeight: .infinity, alignment: .top).padding(.top, 4).transition(.move(edge: .top).combined(with: .opacity))
                    }
                }
            }
        }
        .padding(.horizontal, 16)
        .animation(.spring(duration: 0.4), value: today.airbornePotion == nil)
        .animation(.easeOut(duration: 0.25), value: today.isActive)
        .onChange(of: model.moment, initial: true) { model.observe() }
        .onChange(of: today.phase) { _, phase in model.follow(phase) }
        .onChange(of: model.step, initial: true) { _, step in
            guard let step else { return }
            let words = text(step)
            AccessibilityNotification.Announcement("\(words.title). \(words.detail)").post()
        }
    }

    private func motion(for step: FirstOrbGuide.Step) -> PointingHand.Motion? {
        switch step {
        case .pour, .blend:
            // Her turda başka bir şişeye uğrar: seçim kullanıcınındır.
            let used = Set(today.mix.map(\.potionID))
            // Rafın dışına kaymış şişe gösterilmez.
            let shown = 24...(UIScreen.main.bounds.width - 24)
            let free = today.potions.filter { !used.contains($0.id) }.compactMap { bottles[$0.id] }.filter { shown.contains($0.midX) }
            let points = stride(from: 0, to: free.count, by: 2).map { CGPoint(x: free[$0].midX, y: free[$0].midY + 12) }
            return points.isEmpty ? nil : .press(points)
        case .stir: return .stroke(orb)
        case .save, .farewell: return nil
        }
    }

    // MARK: Metin

    private func text(_ step: FirstOrbGuide.Step) -> (title: String, detail: String) {
        switch step {
        case .pour: (String(localized: "En çok ne hissettin?"), String(localized: "O şişeye basılı tut, küreye dökülsün."))
        case .blend: (String(localized: "Yanına bir duygu daha"), String(localized: "Bugüne karışan ne varsa onu da dök."))
        case .stir: (String(localized: "Şimdi karıştır"), String(localized: "Parmağını kürenin üstünde gezdir."))
        case .save: (String(localized: "Küren hazır"), String(localized: "Kaydet’e dokun, bugünün yerine uçsun."))
        case .farewell: (model.givenName.map { String(localized: "İlk küren yerinde, \($0)") } ?? String(localized: "İlk küren yerinde"),
                         String(localized: "Her gün yenisini doldurursun, haftan yukarıda birikir."))
        }
    }

    private func words(_ step: FirstOrbGuide.Step, size: CGFloat) -> some View {
        let (title, detail) = text(step)
        return VStack(alignment: .leading, spacing: 3) {
            Text(title).font(.rounded(size, .heavy)).foregroundStyle(Color.ink)
            Text(detail).font(.rounded(size - 4)).foregroundStyle(Color.muted).fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("guide-" + step.rawValue)
    }

    // MARK: Kartlar

    private func lesson(_ step: FirstOrbGuide.Step) -> some View {
        let lessons = FirstOrbGuide.Step.lessons, current = lessons.firstIndex(of: step) ?? 0
        return VStack(spacing: 4) {
            words(step, size: 20)
            HStack(spacing: 6) {
                ForEach(lessons.indices, id: \.self) { index in
                    dot(index, current)
                }
                Spacer()
                if step.canSkip {
                    Button(step == .blend ? "Bu kadar yeter" : "Geç", action: model.skipLesson)
                        .font(.rounded(15, .heavy)).foregroundStyle(Color.gold).frame(minHeight: 44).contentShape(Rectangle()).buttonStyle(.plain)
                        .accessibilityIdentifier("guide-skip")
                }
            }
            .frame(height: 30)
        }
        .modifier(GuideCard())
    }

    private func dot(_ index: Int, _ current: Int) -> some View {
        let color: Color = index > current ? .white.opacity(0.2) : index == current ? .gold : .gold.opacity(0.55)
        return Capsule().fill(color).frame(width: index == current ? 22 : 7, height: 7)
    }

    private var farewell: some View {
        HStack(spacing: 14) {
            words(.farewell, size: 17)
            Button("Tamam", action: model.finish).buttonStyle(GoldButtonStyle()).frame(width: 96).accessibilityIdentifier("guide-done")
        }
        .modifier(GuideCard())
    }
}

private struct GuideCard: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(.leading, 20)
            .padding(.trailing, 16)
            .padding(.vertical, 13)
            .background(.surface, in: RoundedRectangle(cornerRadius: 26))
            .overlay(RoundedRectangle(cornerRadius: 26).strokeBorder(.white.opacity(0.12)).allowsHitTesting(false))
            .shadow(color: .black.opacity(0.45), radius: 18, y: 10)
    }
}

/// Ne yapılacağını gösteren parmak: şişeye basılı tutar ya da küreyi okşar.
private struct PointingHand: View {
    enum Motion {
        case press([CGPoint])
        case stroke(StageLayout.Orb)
    }

    private struct Pose {
        var point = CGPoint.zero
        var press = 1.0, fill = 0.0, opacity = 1.0
    }

    let motion: Motion
    @State private var start = Date.now
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private static let pause = 0.7, turn = 2.3

    var body: some View {
        TimelineView(.animation(paused: reduceMotion)) { context in
            let time = reduceMotion ? Self.pause + Self.turn / 2 : context.date.timeIntervalSince(start), current = pose(at: time - Self.pause)
            GlobalPosition(current.point) { hand(current) }
        }
        .accessibilityHidden(true)
    }

    private func hand(_ pose: Pose) -> some View {
        ZStack {
            if case .press = motion {
                Circle().stroke(.white.opacity(0.22), lineWidth: 4)
                Circle().trim(from: 0, to: pose.fill).stroke(Color.gold, style: StrokeStyle(lineWidth: 4, lineCap: .round)).rotationEffect(.degrees(-90))
            } else {
                Circle().fill(RadialGradient(colors: [.gold.opacity(0.5), .clear], center: .center, startRadius: 0, endRadius: 24))
            }
        }
        .frame(width: 46, height: 46)
        .opacity(pose.press)
        .overlay {
            Image(systemName: "hand.point.up.left.fill")
                .font(.system(size: 34))
                .foregroundStyle(Color.ink)
                .shadow(color: .black.opacity(0.6), radius: 5, y: 4)
                .scaleEffect(1.12 - pose.press * 0.16, anchor: .topLeading)
                .offset(x: 15, y: 17)
        }
        .opacity(pose.opacity)
    }

    private func pose(at time: Double) -> Pose {
        guard time > 0 else { return Pose(opacity: 0) }
        switch motion {
        case let .press(points):
            let turns = time / Self.turn, k = turns - turns.rounded(.down), target = points[Int(turns) % points.count]
            let press = Self.smooth(0.14, 0.26, k) * (1 - Self.smooth(0.80, 0.90, k))
            return Pose(point: CGPoint(x: target.x, y: target.y + (1 - press) * 16), press: press, fill: Self.smooth(0.24, 0.80, k),
                        opacity: Self.smooth(0, 0.12, k) * (1 - Self.smooth(0.88, 1, k)))
        case let .stroke(orb):
            let angle = time * 2.1
            return Pose(point: CGPoint(x: orb.center.x + cos(angle) * orb.radius * 0.5, y: orb.center.y + sin(angle * 2) * orb.radius * 0.26), opacity: Self.smooth(0, 0.4, time))
        }
    }

    private static func smooth(_ from: Double, _ to: Double, _ value: Double) -> Double {
        let t = min(1, max(0, (value - from) / (to - from)))
        return t * t * (3 - 2 * t)
    }
}

/// Dikkati bir düğmeye ya da güne çeken, genişleyip sönen altın halka.
struct PulseRing<Outline: Shape>: View {
    let shape: Outline
    let reach: CGFloat
    @State private var isOut = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        shape.stroke(Color.gold, lineWidth: 2)
            .padding(isOut ? -reach : 0)
            .opacity(isOut ? 0 : 0.85)
            .onAppear {
                guard !reduceMotion else { return }
                withAnimation(.easeOut(duration: 1.6).repeatForever(autoreverses: false)) { isOut = true }
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}
