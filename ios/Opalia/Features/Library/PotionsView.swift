import OpaliaCore
import SwiftUI

/// Katlı iksir rafı ve hazır paletler.
struct PotionsView: View {
    let store: JournalStore
    let sound: SoundPlaying
    let toaster: Toaster
    let router: AppRouter
    @State private var isConfirmingReset = false

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                cabinet { potionTiers }
                HStack {
                    Text("Hazır paletler").font(.rounded(18, .heavy)).foregroundStyle(Color.ink)
                    Spacer()
                    Button("Varsayılana dön") { isConfirmingReset = true }.font(.rounded(15, .bold)).foregroundStyle(Color.muted).frame(minHeight: 44)
                }
                .padding(.horizontal, 8)
                .padding(.top, 8)
                cabinet { themeTiers }
                Text("Palet, elle düzenlediğin ve kendi eklediğin iksirlere dokunmaz. Geçmiş küreler değişmez.")
                    .font(.rounded(14)).foregroundStyle(Color.muted).padding(.horizontal, 8)
            }
            .padding(.horizontal, 14)
            .padding(.top, 16)
            .padding(.bottom, 120)
        }
        .scrollIndicators(.hidden)
        .confirmationDialog("Hazır iksirler ilk haline dönsün mü?", isPresented: $isConfirmingReset, titleVisibility: .visible) {
            Button("Varsayılana dön", role: .destructive) {
                withAnimation { store.update { $0.shelf.restoreDefaults() } }
                toaster.show(String(localized: "Varsayılan iksirler geri geldi"))
            }
        } message: {
            Text("Hazır iksirlerde yaptığın ad ve renk değişiklikleri silinir. Kendi eklediklerin kalır.")
        }
    }

    private func cabinet<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        VStack(spacing: 10, content: content)
            .padding(12)
            .background(Color(HexColor(0x141315)).opacity(0.94), in: RoundedRectangle(cornerRadius: 28))
            .overlay(RoundedRectangle(cornerRadius: 28).strokeBorder(Color.hairline))
    }

    @ViewBuilder private var potionTiers: some View {
        let potions = store.shelf.potions
        ForEach(Array(stride(from: 0, to: potions.count, by: 4)), id: \.self) { start in
            ShelfTier(items: Array(potions[start..<min(potions.count, start + 4)]), columns: 4, title: \.name, glow: { $0.isHidden ? nil : Color($0.color) }) { potion in
                Button { router.panel = .potion(potion.id) } label: { BottleImage(color: potion.color, shape: potion.shape, width: 64).opacity(potion.isHidden ? 0.35 : 1) }
                    .buttonStyle(PressScaleStyle())
                    .accessibilityLabel(Text("\(potion.name) iksirini düzenle"))
                    .accessibilityIdentifier("potion-\(potion.id)")
            }
            .padding(.top, 10)
            .background(LinearGradient(colors: [.white.opacity(0.045), .clear], startPoint: .top, endPoint: .bottom))
        }
        Button { router.panel = .potion(nil) } label: {
            Label("Yeni iksir", systemImage: "plus.circle").font(.rounded(16, .bold)).foregroundStyle(Color.gold).frame(maxWidth: .infinity, minHeight: 48)
        }
        .buttonStyle(PressScaleStyle())
        .accessibilityIdentifier("new-potion")
    }

    private var themeTiers: some View {
        ForEach(PaletteTheme.allCases, id: \.self) { theme in
            let isOn = store.shelf.theme == theme
            Button {
                withAnimation(.snappy) { store.update { $0.shelf.apply(theme) } }
                sound.play(.clink(volume: 0.07))
            } label: {
                VStack(alignment: .leading, spacing: 5) {
                    HStack(spacing: 0) {
                        ForEach(Emotion.allCases, id: \.self) { ColorBead(color: Color(theme.apply(to: $0.color)), size: 23).frame(maxWidth: .infinity) }
                    }
                    RoundedRectangle(cornerRadius: 2).fill(isOn ? Color.gold : .white.opacity(0.35)).frame(height: 4)
                    Text(theme.name).font(.rounded(14, .bold)).foregroundStyle(isOn ? Color.gold : .muted)
                }
                .padding(.vertical, 5)
                .contentShape(Rectangle())
            }
            .buttonStyle(PressScaleStyle())
            .accessibilityAddTraits(isOn ? .isSelected : [])
            .accessibilityLabel(Text(theme.name))
        }
    }
}
