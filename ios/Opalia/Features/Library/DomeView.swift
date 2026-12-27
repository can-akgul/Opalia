import OpaliaCore
import SwiftUI

struct DomeView: View {
    @State var model: DomeViewModel
    let router: AppRouter

    var body: some View {
        VStack(spacing: 10) {
            period
            DomeStage(model: model, router: router)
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
                Text(model.periodTitle).font(.rounded(15, .heavy)).foregroundStyle(Color.ink).lineLimit(1).minimumScaleFactor(0.8)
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

    private var controls: some View {
        HStack(spacing: 8) {
            if model.isClose {
                RoundButton(icon: "arrow.down.right.and.arrow.up.left", label: "Fanusun tamamı", action: model.showAll)
            } else {
                RoundButton(icon: "minus", label: "Uzaklaş") { model.zoom(by: 0.8) }
            }
            RoundButton(icon: "plus", label: "Yakınlaş") { model.zoom(by: 1.3) }
            Chip(title: Text("Karıştır"), isOn: false, action: model.shake)
            Chip(title: Text("Takımyıldızı"), isOn: model.isConstellation, action: model.toggleConstellation)
        }
        .lineLimit(1)
        .minimumScaleFactor(0.8)
        .padding(.horizontal, 14)
    }

    @ViewBuilder private var selection: some View {
        if let record = model.selected {
            HStack(spacing: 8) {
                RoundButton(icon: "chevron.left", label: "Önceki gün") { model.walk(-1) }.disabled(!model.canWalk(-1))
                Button { router.open(record.day) } label: {
                    HStack(spacing: 10) {
                        OrbImage(look: record.look, size: 46)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(record.day.longName).font(.rounded(16, .heavy)).foregroundStyle(Color.ink)
                            Text(verbatim: zip(record.look.mix, record.look.mix.percents).prefix(2).map { "\($0.name) \($1.percentText)" }.joined(separator: " · "))
                                .font(.rounded(14)).foregroundStyle(Color.muted)
                        }
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                        Spacer(minLength: 0)
                        Image(systemName: "chevron.right").font(.system(size: 14, weight: .bold)).foregroundStyle(Color.gold)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 9)
                    .background(.surface, in: RoundedRectangle(cornerRadius: 24))
                    .overlay(RoundedRectangle(cornerRadius: 24).strokeBorder(Color.hairline))
                }
                .buttonStyle(PressScaleStyle())
                .accessibilityIdentifier("dome-selection")
                RoundButton(icon: "chevron.right", label: "Sonraki gün") { model.walk(1) }.disabled(!model.canWalk(1))
            }
            .padding(.horizontal, 14)
            .transition(.move(edge: .bottom).combined(with: .opacity))
        } else {
            Text(model.hint)
                .font(.rounded(15)).foregroundStyle(Color.muted).multilineTextAlignment(.center).padding(.horizontal, 30)
        }
    }
}

/// Cam, kaide ve küreler. Kamera her kare oynayabildiği için ekranın kalanından ayrı durur.
private struct DomeStage: View {
    let model: DomeViewModel
    let router: AppRouter
    @State private var pinch: CGFloat = 1
    @State private var lastDrag = CGSize.zero

    var body: some View {
        GeometryReader { proxy in
            let layout = DomeScene.geometry(in: proxy.size), camera = model.camera
            ZStack {
                ZStack {
                    Ellipse().fill(.black.opacity(0.5)).frame(width: layout.radius * 1.9, height: layout.radius * 0.2).blur(radius: 12)
                        .position(x: layout.center.x, y: layout.center.y + layout.radius * 1.34)
                    DomeFurnitureImage(part: .baseBack, layout: layout)
                    DomeFurnitureImage(part: .glassBack, layout: layout)
                }
                .modifier(Follow(camera: camera, layout: layout, size: proxy.size))
                MetalCanvas(isPaused: router.panel != nil, framesPerSecond: 60, render: model.scene.render)
                ZStack {
                    // İçeri girerken öndeki cam yolu kapatmaz.
                    DomeFurnitureImage(part: .glassFront, layout: layout).opacity(1 - 0.75 * min(1, max(0, (camera.zoom - 1.1) / 1.2)))
                    DomeFurnitureImage(part: .baseFront, layout: layout)
                    plaque(layout)
                }
                .modifier(Follow(camera: camera, layout: layout, size: proxy.size))
                if model.isLoading { ProgressView().tint(.gold).position(layout.center) }
            }
            .mask { edges(softness: min(0.09, max(0, camera.zoom - 1) * 0.12)) }
        }
        .contentShape(Rectangle())
        .gesture(turn)
        .simultaneousGesture(magnify)
        .clipped()
        .accessibilityElement()
        .accessibilityIdentifier("dome")
        .accessibilityLabel(Text("Küre fanusu"))
        .accessibilityValue(Text("\(model.records.count) küre"))
    }

    private var turn: some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { value in
                // Dokunurken oynayan parmak kilidi açmaz.
                guard model.scene.isTouching || hypot(value.translation.width, value.translation.height) > 8 else { return }
                if model.scene.isTouching {
                    model.scene.drag(by: CGSize(width: value.translation.width - lastDrag.width, height: value.translation.height - lastDrag.height))
                }
                model.scene.isTouching = true
                lastDrag = value.translation
            }
            .onEnded { value in
                let wasTap = !model.scene.isTouching
                model.scene.isTouching = false
                lastDrag = .zero
                if wasTap, let day = model.select(at: value.location) { router.open(day) }
            }
    }

    private var magnify: some Gesture {
        MagnifyGesture()
            .onChanged { value in
                model.zoom(by: value.magnification / pinch, around: value.startLocation)
                pinch = value.magnification
            }
            .onEnded { _ in pinch = 1 }
    }

    private func plaque(_ layout: (center: CGPoint, radius: Double)) -> some View {
        Text(verbatim: model.periodTitle)
            .font(.rounded(layout.radius * 0.073, .heavy))
            .foregroundStyle(Color(HexColor(0x3A2407)))
            .shadow(color: Color(HexColor(0xFFE9B0)).opacity(0.55), radius: 0, y: 0.8)
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .frame(width: layout.radius * 0.46)
            .position(x: layout.center.x, y: layout.center.y + layout.radius * DomeFurniture.plaqueY)
    }

    /// Yakınken görüntü üstte ve altta sertçe kesilmez.
    private func edges(softness: Double) -> some View {
        LinearGradient(stops: [.init(color: softness > 0 ? .clear : .black, location: 0), .init(color: .black, location: softness),
                               .init(color: .black, location: 1 - softness), .init(color: softness > 0 ? .clear : .black, location: 1)],
                       startPoint: .top, endPoint: .bottom)
    }

    /// Cam ve kaide kürelerle aynı kamerayı izler; yeniden çizilmez, büyütülüp kaydırılır.
    private struct Follow: ViewModifier {
        let camera: DomeCamera
        let layout: (center: CGPoint, radius: Double)
        let size: CGSize

        func body(content: Content) -> some View {
            content
                .scaleEffect(camera.zoom, anchor: UnitPoint(x: layout.center.x / max(1, size.width), y: layout.center.y / max(1, size.height)))
                .offset(x: camera.offset.x * layout.radius, y: camera.offset.y * layout.radius)
        }
    }
}

/// Kaide ya da camın bir katmanı.
private struct DomeFurnitureImage: View {
    let part: FurniturePart
    let layout: (center: CGPoint, radius: Double)
    @Environment(\.displayScale) private var scale

    var body: some View {
        if layout.radius > 1 {
            let (half, center) = DomeFurniture.frame(part)
            Image(uiImage: SnapshotStudio.shared.dome(part, radius: layout.radius, scale: scale))
                .resizable()
                .frame(width: layout.radius * Double(half.x) * 2, height: layout.radius * Double(half.y) * 2)
                .position(x: layout.center.x, y: layout.center.y - layout.radius * Double(center.y))
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
    }
}
