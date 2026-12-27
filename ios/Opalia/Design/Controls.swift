import SwiftUI

/// Alt kenarında koyu altın dudağı olan, basınca çöken ana düğme.
struct GoldButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        let pressed = configuration.isPressed
        configuration.label
            .font(.rounded(17, .heavy))
            .foregroundStyle(Color(red: 0.20, green: 0.12, blue: 0.02))
            .frame(maxWidth: .infinity, minHeight: 50)
            .background {
                Capsule().fill(Color(red: 0.66, green: 0.40, blue: 0.08))
                Capsule()
                    .fill(LinearGradient(colors: [Color(red: 1, green: 0.90, blue: 0.64), Color(red: 0.96, green: 0.70, blue: 0.24)], startPoint: .top, endPoint: .bottom))
                    .overlay(Capsule().strokeBorder(.white.opacity(0.35), lineWidth: 1).mask(LinearGradient(colors: [.white, .clear], startPoint: .top, endPoint: .center)))
                    .padding(.bottom, pressed ? 1 : 4)
            }
            .offset(y: pressed ? 2 : 0)
            .opacity(isEnabled ? 1 : 0.38)
            .animation(.spring(duration: 0.18), value: pressed)
            .contentShape(Capsule())
    }
}

struct QuietButtonStyle: ButtonStyle {
    var tint: Color = .field
    var fillsWidth = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.rounded(16, .bold))
            .foregroundStyle(Color.ink)
            .padding(.horizontal, 18)
            .frame(maxWidth: fillsWidth ? .infinity : nil, minHeight: 48)
            .background(tint, in: Capsule())
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .animation(.spring(duration: 0.18), value: configuration.isPressed)
            .contentShape(Capsule())
    }
}

struct RoundButton: View {
    let icon: String
    let label: LocalizedStringKey
    var tint: Color = .ink
    var fill: Color = .field
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(tint)
                .frame(width: 44, height: 44)
                .background(fill, in: Circle())
                .contentShape(Circle())
        }
        .buttonStyle(PressScaleStyle())
        .accessibilityLabel(Text(label))
    }
}

struct PressScaleStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.93 : 1)
            .opacity(isEnabled ? 1 : 0.32)
            .animation(.spring(duration: 0.18), value: configuration.isPressed)
    }
}

struct Chip: View {
    let title: Text
    let isOn: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            title
                .font(.rounded(15, .bold))
                .foregroundStyle(isOn ? Color.night : .ink)
                .padding(.horizontal, 15)
                .frame(minHeight: 44)
                .background(isOn ? Color.ink : .field, in: Capsule())
        }
        .buttonStyle(PressScaleStyle())
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}

/// Kapsül içinde kayan seçim.
struct PillPicker<Value: Hashable>: View {
    @Binding var selection: Value
    let options: [(value: Value, title: LocalizedStringKey)]
    var compact = false
    @Namespace private var space

    var body: some View {
        HStack(spacing: 0) {
            ForEach(options, id: \.value) { option in
                Button { withAnimation(.spring(duration: 0.32)) { selection = option.value } } label: {
                    Text(option.title)
                        .font(.rounded(compact ? 14 : 16, .bold))
                        .foregroundStyle(selection == option.value ? Color.night : .muted)
                        .lineLimit(1)
                        .fixedSize(horizontal: compact, vertical: false) // dar satırda kısalan başka bir metin olsun
                        .padding(.horizontal, compact ? 13 : 4)
                        .frame(maxWidth: compact ? nil : .infinity, minHeight: compact ? 36 : 40)
                        .background {
                            if selection == option.value { Capsule().fill(Color.ink).matchedGeometryEffect(id: "pill", in: space) }
                        }
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(selection == option.value ? .isSelected : [])
            }
        }
        .padding(4)
        .background(.white.opacity(0.11), in: Capsule())
    }
}

extension View {
    /// Kaydırılan içerik saatin ve sekme çubuğunun altına girmeden kaybolur.
    /// `bottom`, ekranın en altından başlayan ve sekme çubuğunu örten paydır.
    func edgeFade(top: CGFloat, bottom: CGFloat) -> some View {
        mask {
            VStack(spacing: 0) {
                LinearGradient(colors: [.clear, .black], startPoint: .top, endPoint: .bottom).frame(height: top)
                Color.black
                LinearGradient(colors: [.black, .clear], startPoint: .top, endPoint: .bottom).frame(height: 28)
                Color.clear.frame(height: bottom)
            }
            .ignoresSafeArea(edges: .bottom)
        }
    }
}
