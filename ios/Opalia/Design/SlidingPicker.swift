import SwiftUI

/// Yerlerin ve parmağın ölçüldüğü ortak koordinat alanı.
private let space = "slots"

/// Dokunarak ya da parmağı üstünde gezdirerek seçim. Kapsül parmağı izler; altından geçen
/// yazılar kapsülün örttüğü kadar renk değiştirir. Seçim parmak kalkınca yapılır.
struct SlidingPicker<Value: Hashable, Label: View>: View {
    @Binding var selection: Value
    let options: [Value]
    var spacing: CGFloat = 0
    /// Kapalıysa yalnızca dokunarak seçilir.
    var isDraggable = true
    let tint: Color
    /// Saydam olmamalı: alttaki soluk yazıyı örter.
    let capsule: Color
    var identifier: (Value) -> String = { _ in "" }
    @ViewBuilder let label: (Value) -> Label

    @State private var slots: [Value: CGRect] = [:]
    @GestureState(resetTransaction: Transaction(animation: .spring(duration: 0.32))) private var finger: CGFloat?

    private var track: SlideTrack { SlideTrack(slots: options.compactMap { slots[$0] }) }
    private var thumb: CGRect? { finger.flatMap { track.thumb(at: $0) } ?? slots[selection] }
    /// Kapsülün o an en yakın olduğu seçenek.
    private var hovered: Value { finger.flatMap { track.nearest(to: $0) }.map { options[$0] } ?? selection }

    var body: some View {
        HStack(spacing: spacing) {
            ForEach(options, id: \.self) { option in
                Button { choose(option) } label: { label(option).contentShape(Capsule()) }
                    .buttonStyle(StillButtonStyle())
                    .accessibilityAddTraits(selection == option ? .isSelected : [])
                    .accessibilityIdentifier(identifier(option))
                    .onGeometryChange(for: CGRect.self) { $0.frame(in: .named(space)) } action: { slots[option] = $0 }
            }
        }
        .foregroundStyle(Color.muted)
        .overlay { highlight }
        .highPriorityGesture(drag, including: isDraggable ? .all : .subviews)
        .coordinateSpace(.named(space))
        .sensoryFeedback(.selection, trigger: hovered) { _, _ in finger != nil }
    }

    private var highlight: some View {
        HStack(spacing: spacing) {
            ForEach(options, id: \.self) { label($0) }
        }
        .foregroundStyle(tint)
        .background(capsule)
        .mask(alignment: .topLeading) {
            if let thumb {
                Capsule().frame(width: thumb.width, height: thumb.height).offset(x: thumb.minX, y: thumb.minY)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private var drag: some Gesture {
        DragGesture(minimumDistance: 8, coordinateSpace: .named(space))
            .updating($finger) { value, finger, transaction in
                finger = value.location.x
                transaction.animation = .interactiveSpring(response: 0.18, dampingFraction: 0.86)
            }
            .onEnded { value in
                if let index = track.landing(from: value.location.x, predicted: value.predictedEndLocation.x) { choose(options[index]) }
            }
    }

    private func choose(_ option: Value) {
        withAnimation(.spring(duration: 0.32)) { selection = option }
    }
}

/// Basınca kıpırdamaz; üstteki renkli kopyayla hep aynı yerde durur.
private struct StillButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View { configuration.label }
}
