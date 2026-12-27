import SwiftUI

/// Alttan yarıya kadar yükselen panel. Arkadaki küre görünür kalır.
struct Panel<Content: View>: View {
    var height: CGFloat?
    var hero: AnyView?
    let close: () -> Void
    @ViewBuilder let content: Content
    @State private var drag: CGFloat = 0

    var body: some View {
        content
            .padding(.horizontal, 20)
            .padding(.top, 22)
            .frame(maxWidth: .infinity, alignment: .leading)
            .frame(height: height, alignment: .top)
            .background {
                UnevenRoundedRectangle(topLeadingRadius: 32, topTrailingRadius: 32)
                    .fill(.surface)
                    .overlay(UnevenRoundedRectangle(topLeadingRadius: 32, topTrailingRadius: 32).strokeBorder(.white.opacity(0.12)).mask(LinearGradient(colors: [.white, .clear], startPoint: .top, endPoint: .center)))
                    .shadow(color: .black.opacity(0.5), radius: 30, y: -10)
                    .ignoresSafeArea(edges: .bottom)
            }
            .overlay(alignment: .top) {
                Capsule().fill(.white.opacity(0.18)).frame(width: 38, height: 4).padding(.top, 8)
                    .frame(maxWidth: .infinity).frame(height: 26, alignment: .top).contentShape(Rectangle())
                    .gesture(dismissDrag)
                    .accessibilityHidden(true)
            }
            .overlay(alignment: .top) { hero.allowsHitTesting(false) }
            .offset(y: max(0, drag))
            .accessibilityElement(children: .contain)
            .accessibilityAddTraits(.isModal)
            .accessibilityAction(.escape, close)
    }

    private var dismissDrag: some Gesture {
        DragGesture(coordinateSpace: .global)
            .onChanged { drag = $0.translation.height }
            .onEnded { value in
                if value.predictedEndTranslation.height > 140 { close() }
                withAnimation(.spring(duration: 0.3)) { drag = 0 }
            }
    }
}

/// Paneli ekrana yerleştirir: karartma, dışına dokununca kapanma, alttan geliş.
struct PanelHost<Item: Identifiable, Body: View>: ViewModifier {
    @Binding var item: Item?
    var dims = true
    @ViewBuilder let panel: (Item) -> Body

    func body(content: Content) -> some View {
        content.overlay(alignment: .bottom) {
            ZStack(alignment: .bottom) {
                if let item {
                    Color.black.opacity(dims ? 0.55 : 0.001)
                        .ignoresSafeArea()
                        .onTapGesture { dismiss() }
                        .transition(.opacity)
                        .accessibilityHidden(true)
                    panel(item).transition(.move(edge: .bottom))
                }
            }
            .animation(.spring(duration: 0.42, bounce: 0.12), value: item?.id)
        }
    }

    private func dismiss() {
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
        item = nil
    }
}

extension View {
    func panel<Item: Identifiable, Body: View>(item: Binding<Item?>, dims: Bool = true, @ViewBuilder content: @escaping (Item) -> Body) -> some View {
        modifier(PanelHost(item: item, dims: dims, panel: content))
    }
}

/// Üstten kısa süre görünen bilgi satırı.
@MainActor @Observable
final class Toaster {
    private(set) var message: String?
    @ObservationIgnored private var timer: Task<Void, Never>?

    func show(_ message: String) {
        self.message = message
        UIAccessibility.post(notification: .announcement, argument: message)
        timer?.cancel()
        timer = Task {
            try? await Task.sleep(for: .seconds(2.6))
            if !Task.isCancelled { self.message = nil }
        }
    }
}

struct ToastOverlay: View {
    let toaster: Toaster

    var body: some View {
        ZStack {
            if let message = toaster.message {
                Text(message)
                    .font(.rounded(15))
                    .foregroundStyle(Color.ink)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 12)
                    .background(.surface, in: RoundedRectangle(cornerRadius: 22))
                    .overlay(RoundedRectangle(cornerRadius: 22).strokeBorder(.white.opacity(0.12)))
                    .shadow(color: .black.opacity(0.45), radius: 18, y: 10)
                    .padding(.horizontal, 28)
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .frame(maxHeight: .infinity, alignment: .top)
        .padding(.top, 6)
        .animation(.spring(duration: 0.35), value: toaster.message)
        .allowsHitTesting(false)
    }
}
