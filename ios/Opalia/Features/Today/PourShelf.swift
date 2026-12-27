import OpaliaCore
import SwiftUI

/// Döküm rafı: iki katta en çok 14 şişe. Kaydırılmaz; basılı tutmak döker.
struct PourShelf: View {
    let model: TodayViewModel
    @Binding var frames: [String: CGRect]
    /// İlk kürede ilk şişe nefes alır; anlatım sürerken yeri parmak gösterir.
    var showsHint = true
    /// İlk karede de doğru olmalı; yoksa raf açılırken boy değiştirir.
    @State private var width = UIScreen.main.bounds.width
    @State private var pressed: String?
    @State private var breathes = false

    var body: some View {
        let potions = model.potions, columns = max(4, (potions.count + 1) / 2)
        let bottleWidth = max(24, min(UIScreen.main.bounds.height < 700 ? 42 : 50, (width - 40) / CGFloat(columns) - 6))
        VStack(spacing: 6) {
            ForEach(Array(stride(from: 0, to: potions.count, by: columns)), id: \.self) { start in
                ShelfTier(items: Array(potions[start..<min(potions.count, start + columns)]), columns: columns, bottleWidth: bottleWidth, title: \.name,
                          glow: { model.airbornePotion == $0.id ? nil : Color($0.color) }) { potion in
                    bottle(potion, width: bottleWidth, isHint: showsHint && model.isFirstOrb && potion == potions.first)
                }
            }
        }
        .padding(.horizontal, 12)
        .frame(maxWidth: .infinity)
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
    }

    private func bottle(_ potion: Potion, width: CGFloat, isHint: Bool) -> some View {
        BottleImage(color: potion.color, shape: potion.shape, width: width)
            .scaleEffect(isHint && breathes ? 1.07 : 1, anchor: .bottom)
            .opacity(model.airbornePotion == potion.id ? 0 : 1)
            .modifier(Shake(count: model.refusal.potion == potion.id ? model.refusal.count : 0))
            .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { frames[potion.id] = $0 }
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 0)
                .onChanged { _ in
                    guard pressed == nil, let frame = frames[potion.id] else { return }
                    pressed = potion.id
                    model.press(potion, from: frame)
                }
                .onEnded { _ in
                    pressed = nil
                    model.release()
                })
            .onDisappear { if pressed == potion.id { pressed = nil; model.release() } }
            .onAppear { if isHint { withAnimation(.easeInOut(duration: 1.1).repeatForever()) { breathes = true } } }
            .accessibilityElement()
            .accessibilityIdentifier("bottle-\(potion.id)")
            .accessibilityLabel(Text("\(potion.name) dök"))
            .accessibilityAddTraits(.isButton)
            .accessibilityAction { if let frame = frames[potion.id] { model.pourOnce(potion, from: frame) } }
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
