import OpaliaCore
import SwiftUI

struct DomeView: View {
    @State var model: DomeViewModel
    let router: AppRouter
    @State private var pinch: CGFloat = 1
    @State private var lastDrag = CGSize.zero

    var body: some View {
        VStack(spacing: 10) {
            period
            dome
            controls
            selection.frame(height: 72)
            Color.clear.frame(height: 78)
        }
        .padding(.top, 12)
        .task(id: model.contentKey) { await model.load() }
        .onAppear { model.appear() }
        .onDisappear { model.disappear() }
    }

    private var period: some View {
        HStack {
            PillPicker(selection: $model.scope, options: [(.month, "Ay"), (.year, "Yıl"), (.all, "Tümü")], compact: true)
            Spacer()
            if model.scope == .all {
                Text(model.periodTitle).font(.rounded(15, .bold)).foregroundStyle(Color.muted)
            } else {
                step(-1, "chevron.left", "Önceki")
                Text(model.periodTitle).font(.rounded(15, .heavy)).foregroundStyle(Color.ink)
                step(1, "chevron.right", "Sonraki")
            }
        }
        .padding(.horizontal, 18)
    }

    private func step(_ direction: Int, _ icon: String, _ label: LocalizedStringKey) -> some View {
        Button { model.step(direction) } label: { Image(systemName: icon).font(.system(size: 15, weight: .bold)).foregroundStyle(Color.ink).frame(width: 36, height: 44) }
            .buttonStyle(PressScaleStyle())
            .disabled(!model.canStep(direction))
            .accessibilityLabel(Text(label))
    }

    // MARK: Fanus

    private var dome: some View {
        GeometryReader { proxy in
            let layout = DomeScene.geometry(in: proxy.size, zoom: Double(model.zoom))
            ZStack {
                DomeGlass(layer: .back, center: layout.center, radius: layout.radius)
                MetalCanvas(isPaused: router.panel != nil, framesPerSecond: 60, render: model.scene.render)
                DomeGlass(layer: .front, center: layout.center, radius: layout.radius)
                if model.isLoading { ProgressView().tint(.gold).position(layout.center) }
            }
        }
        .contentShape(Rectangle())
        .gesture(DragGesture(minimumDistance: 0)
            .onChanged { value in
                model.scene.isTouching = true
                model.scene.drag(by: CGSize(width: value.translation.width - lastDrag.width, height: value.translation.height - lastDrag.height))
                lastDrag = value.translation
            }
            .onEnded { value in
                model.scene.isTouching = false
                lastDrag = .zero
                if hypot(value.translation.width, value.translation.height) < 8 { model.select(at: value.location) }
            })
        .simultaneousGesture(MagnifyGesture()
            .onChanged { value in
                model.zoom(by: value.magnification / pinch)
                pinch = value.magnification
            }
            .onEnded { _ in pinch = 1 })
        .clipped()
        .accessibilityElement()
        .accessibilityIdentifier("dome")
        .accessibilityLabel(Text("Küre fanusu"))
        .accessibilityValue(Text("\(model.records.count) küre"))
    }

    private var controls: some View {
        HStack(spacing: 8) {
            RoundButton(icon: "minus", label: "Uzaklaş") { withAnimation(.snappy) { model.zoom(by: 0.83) } }
            RoundButton(icon: "plus", label: "Yakınlaş") { withAnimation(.snappy) { model.zoom(by: 1.2) } }
            Chip(title: Text("Karıştır"), isOn: false, action: model.shake)
            Chip(title: Text("Takımyıldızı"), isOn: model.isConstellation, action: model.toggleConstellation)
        }
        .lineLimit(1)
        .minimumScaleFactor(0.8)
        .padding(.horizontal, 14)
    }

    @ViewBuilder private var selection: some View {
        if let record = model.selected {
            Button { router.open(record.day) } label: {
                HStack(spacing: 12) {
                    OrbImage(look: record.look, size: 52)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(record.day.longName).font(.rounded(16, .heavy)).foregroundStyle(Color.ink)
                        Text(verbatim: zip(record.look.mix, record.look.mix.percents).prefix(2).map { "\($0.name) \($1.percentText)" }.joined(separator: " · "))
                            .font(.rounded(14)).foregroundStyle(Color.muted)
                    }
                    .lineLimit(1)
                    Spacer()
                    Image(systemName: "chevron.right").font(.system(size: 14, weight: .bold)).foregroundStyle(Color.gold)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 9)
                .background(.surface, in: RoundedRectangle(cornerRadius: 24))
                .overlay(RoundedRectangle(cornerRadius: 24).strokeBorder(Color.hairline))
            }
            .buttonStyle(PressScaleStyle())
            .padding(.horizontal, 18)
            .transition(.move(edge: .bottom).combined(with: .opacity))
        } else {
            Text(model.records.isEmpty && !model.isLoading ? "İlk küreni döktüğünde evrenin dolmaya başlayacak" : "Bir küreye dokun, o günü gör")
                .font(.rounded(15)).foregroundStyle(Color.muted).multilineTextAlignment(.center).padding(.horizontal, 30)
        }
    }
}

private struct DomeGlass: View {
    enum Layer { case back, front }

    let layer: Layer
    let center: CGPoint
    let radius: Double

    var body: some View {
        Canvas { context, _ in
            let r = radius * 1.03, circle = Path(ellipseIn: CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2))
            switch layer {
            case .back:
                base(&context)
                let glass = Gradient(stops: [.init(color: Color(HexColor(0x788296)).opacity(0.14), location: 0.1), .init(color: Color(HexColor(0x282E3C)).opacity(0.22), location: 0.8), .init(color: Color(HexColor(0xAAB8D2)).opacity(0.24), location: 1)])
                context.fill(circle, with: .radialGradient(glass, center: center, startRadius: 0, endRadius: r))
            case .front:
                let rim = Gradient(stops: [.init(color: .clear, location: 0.82), .init(color: .white.opacity(0.10), location: 0.95), .init(color: .white.opacity(0.42), location: 1)])
                context.fill(circle, with: .radialGradient(rim, center: center, startRadius: 0, endRadius: r))
                context.stroke(circle, with: .color(Color(HexColor(0xFFE096)).opacity(0.75)), lineWidth: 1.6)
                context.translateBy(x: center.x - radius * 0.46, y: center.y - radius * 0.60)
                context.rotate(by: .radians(-0.66))
                let shine = CGRect(x: -radius * 0.34, y: -radius * 0.115, width: radius * 0.68, height: radius * 0.23)
                context.fill(Path(ellipseIn: shine), with: .linearGradient(Gradient(colors: [.white.opacity(0.42), .white.opacity(0.02)]), startPoint: CGPoint(x: 0, y: shine.minY), endPoint: CGPoint(x: 0, y: shine.maxY)))
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func base(_ context: inout GraphicsContext) {
        let top = center.y + radius * 0.94, half = radius * 0.52
        context.fill(Path(ellipseIn: CGRect(x: center.x - half * 1.25, y: top + radius * 0.10, width: half * 2.5, height: radius * 0.14)), with: .color(.black.opacity(0.4)))
        var path = Path()
        path.move(to: CGPoint(x: center.x - half * 0.8, y: top - radius * 0.06))
        path.addLine(to: CGPoint(x: center.x - half, y: top + radius * 0.12))
        path.addQuadCurve(to: CGPoint(x: center.x + half, y: top + radius * 0.12), control: CGPoint(x: center.x, y: top + radius * 0.24))
        path.addLine(to: CGPoint(x: center.x + half * 0.8, y: top - radius * 0.06))
        path.closeSubpath()
        let gold = Gradient(colors: [0x7A4C12, 0xFFDF8E, 0xC98A2B, 0xFFE9B0, 0x6F430E].map { Color(HexColor($0)) })
        context.fill(path, with: .linearGradient(gold, startPoint: CGPoint(x: center.x - half, y: top), endPoint: CGPoint(x: center.x + half, y: top)))
    }
}
