import OpaliaCore
import SwiftUI

/// Hazır paletler. Panel açıkken arkadaki raf görünür kalır, seçim anında rafa yansır.
struct PalettePanel: View {
    @State var model: PotionShelfViewModel
    let onClose: () -> Void
    @State private var isConfirmingReset = false

    var body: some View {
        Panel(close: onClose) {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("Hazır paletler").font(.rounded(21, .heavy)).accessibilityAddTraits(.isHeader)
                    Spacer()
                    Button("Varsayılana dön") { isConfirmingReset = true }.font(.rounded(14, .bold)).foregroundStyle(Color.muted).frame(minHeight: 44).padding(.trailing, 6)
                    RoundButton(icon: "xmark", label: "Kapat", action: onClose).accessibilityIdentifier("close-panel")
                }
                VStack(spacing: 4) {
                    ForEach(PaletteTheme.allCases, id: \.self) { row($0) }
                }
                Text("Elle düzenlediğin ve eklediğin iksirler değişmez.")
                    .font(.rounded(13)).foregroundStyle(Color.muted).frame(maxWidth: .infinity).padding(.bottom, 10)
            }
            .foregroundStyle(Color.ink)
        }
        .confirmationDialog("Hazır iksirler ilk haline dönsün mü?", isPresented: $isConfirmingReset, titleVisibility: .visible) {
            Button("Varsayılana dön", role: .destructive) { model.restoreDefaults() }
        } message: {
            Text("Hazır iksirlerde yaptığın ad ve renk değişiklikleri silinir. Kendi eklediklerin kalır.")
        }
    }

    private func row(_ theme: PaletteTheme) -> some View {
        let isOn = model.theme == theme
        return Button { model.apply(theme) } label: {
            HStack(spacing: 12) {
                OrbImage(look: model.sample(theme), size: 44)
                VStack(alignment: .leading, spacing: 5) {
                    Text(theme.name).font(.rounded(16, .bold)).foregroundStyle(Color.ink)
                    HStack(spacing: 4) {
                        ForEach(Emotion.allCases, id: \.self) { ColorBead(color: Color(theme.apply(to: $0.color)), size: 14) }
                    }
                }
                Spacer(minLength: 0)
                Image(systemName: "checkmark.circle.fill").font(.system(size: 21, weight: .bold)).foregroundStyle(Color.gold).opacity(isOn ? 1 : 0)
            }
            .padding(.horizontal, 10)
            .frame(minHeight: 57)
            .background(isOn ? Color.field : .clear, in: RoundedRectangle(cornerRadius: 20))
            .contentShape(Rectangle())
        }
        .buttonStyle(PressScaleStyle())
        .accessibilityLabel(Text(theme.name))
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}
