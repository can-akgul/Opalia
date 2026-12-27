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
            let resting = DomeScene.geometry(in: proxy.size, zoom: 1)
            ZStack {
                Ellipse().fill(.black.opacity(0.5)).frame(width: layout.radius * 1.9, height: layout.radius * 0.2).blur(radius: 12)
                    .position(x: layout.center.x, y: layout.center.y + layout.radius * 1.34)
                DomeFurnitureImage(part: .baseBack, layout: layout, baseRadius: resting.radius)
                DomeFurnitureImage(part: .glassBack, layout: layout, baseRadius: resting.radius)
                MetalCanvas(isPaused: router.panel != nil, framesPerSecond: 60, render: model.scene.render)
                DomeFurnitureImage(part: .glassFront, layout: layout, baseRadius: resting.radius)
                DomeFurnitureImage(part: .baseFront, layout: layout, baseRadius: resting.radius)
                Text(verbatim: model.periodTitle)
                    .font(.rounded(layout.radius * 0.073, .heavy))
                    .foregroundStyle(Color(HexColor(0x3A2407)))
                    .shadow(color: Color(HexColor(0xFFE9B0)).opacity(0.55), radius: 0, y: 0.8)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .frame(width: layout.radius * 0.46)
                    .position(x: layout.center.x, y: layout.center.y + layout.radius * DomeFurniture.plaqueY)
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

/// Kaide ya da camın bir katmanı. Yakınlaştırırken yeniden çizilmez, büyütülür.
private struct DomeFurnitureImage: View {
    let part: FurniturePart
    let layout: (center: CGPoint, radius: Double)
    let baseRadius: Double
    @Environment(\.displayScale) private var scale

    var body: some View {
        if baseRadius > 1 {
            let (half, center) = DomeFurniture.frame(part)
            Image(uiImage: SnapshotStudio.shared.dome(part, radius: baseRadius, scale: scale))
                .resizable()
                .frame(width: layout.radius * Double(half.x) * 2, height: layout.radius * Double(half.y) * 2)
                .position(x: layout.center.x, y: layout.center.y - layout.radius * Double(center.y))
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
    }
}
