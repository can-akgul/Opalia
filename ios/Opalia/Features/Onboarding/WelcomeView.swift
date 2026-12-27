import SwiftUI

/// Kürenin altında sırayla açılan sorular. Küre arkadaki Bugün ekranınındır, anlatıma geçerken yerinden kayar.
struct WelcomeView: View {
    @Bindable var model: OnboardingViewModel
    @FocusState private var isNaming: Bool

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .top) {
                Color.black.opacity(0.001).onTapGesture { isNaming = false } // arkadaki küre dokunuş almaz
                VStack(spacing: 0) {
                    if let question = model.question { content(question).id(question).transition(Self.turn) }
                }
                .padding(.horizontal, 28)
                .padding(.top, proxy.size.height * 0.36)
                if model.question != .ready { promise.frame(maxHeight: .infinity, alignment: .bottom).padding(.bottom, 44).transition(.opacity) }
            }
            .frame(maxWidth: .infinity)
        }
        .ignoresSafeArea()
        .foregroundStyle(Color.ink)
    }

    private static let turn = AnyTransition.asymmetric(insertion: .opacity.combined(with: .offset(y: 18)), removal: .opacity.combined(with: .offset(y: -14)))

    private func content(_ question: OnboardingViewModel.Question) -> some View {
        VStack(spacing: 0) {
            title(question)
                .font(.rounded(27, .heavy))
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            switch question {
            case .name:
                TextField("Adın", text: $model.name)
                    .focused($isNaming)
                    .textContentType(.givenName)
                    .textInputAutocapitalization(.words)
                    .autocorrectionDisabled()
                    .submitLabel(.continue)
                    .onSubmit(model.next)
                    .multilineTextAlignment(.center)
                    .font(.rounded(22, .heavy))
                    .frame(height: 58)
                    .background(Color.field, in: RoundedRectangle(cornerRadius: 20))
                    .overlay(RoundedRectangle(cornerRadius: 20).strokeBorder(Color.gold.opacity(isNaming ? 0.55 : 0), lineWidth: 2))
                    .frame(maxWidth: 300)
                    .padding(.top, 22)
                    .accessibilityIdentifier("welcome-name")
            case .age:
                AgeDial(age: $model.age).padding(.horizontal, -28).padding(.top, 14)
            case .ready:
                Text("Bugün hissettiklerin renk olup bu kürede toplanacak.")
                    .font(.rounded(17)).foregroundStyle(Color.muted).multilineTextAlignment(.center).frame(maxWidth: 300).padding(.top, 12)
            }
            Button(question == .ready ? "Başlayalım" : "Devam") {
                isNaming = false
                model.next()
            }
            .buttonStyle(GoldButtonStyle())
            .disabled(!model.canContinue)
            .frame(maxWidth: 300)
            .padding(.top, 18)
            .accessibilityIdentifier("welcome-next")
            if question != .ready {
                Button("Geç") {
                    isNaming = false
                    model.skip()
                }
                .font(.rounded(15, .bold)).foregroundStyle(Color.muted).frame(minWidth: 80, minHeight: 44).contentShape(Rectangle()).buttonStyle(.plain)
                .padding(.top, 4)
                .accessibilityIdentifier("welcome-skip")
            }
        }
        .frame(maxWidth: .infinity)
    }

    private func title(_ question: OnboardingViewModel.Question) -> some View {
        VStack(spacing: 2) {
            switch question {
            case .name:
                Text("Merhaba.")
                Text("Sana nasıl seslenelim?")
            case .age:
                if let name = model.givenName { Text("Memnun olduk, \(name).") }
                Text("Kaç yaşındasın?")
            case .ready:
                if let name = model.givenName { Text("Hadi \(name), ilk küremizi birlikte dolduralım") } else { Text("Hadi, ilk küremizi birlikte dolduralım") }
            }
        }
        .accessibilityElement(children: .combine)
    }

    private var promise: some View {
        Label("Adın ve yaşın yalnızca bu telefonda kalır.", systemImage: "lock.fill")
            .font(.rounded(14)).foregroundStyle(Color.muted).padding(.horizontal, 24)
    }
}

/// Yatay yaş kadranı. Ortadaki sayı büyür ve altına döner.
private struct AgeDial: View {
    @Binding var age: Int
    @State private var width = UIScreen.main.bounds.width

    private static let cell: CGFloat = 58, height: CGFloat = 74

    var body: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 0) {
                ForEach(Array(OnboardingViewModel.ages), id: \.self) { value in number(value) }
            }
            .scrollTargetLayout()
        }
        .scrollIndicators(.hidden)
        .contentMargins(.horizontal, max(0, (width - Self.cell) / 2), for: .scrollContent)
        .scrollTargetBehavior(.viewAligned)
        .scrollPosition(id: centered, anchor: .center)
        .frame(height: Self.height)
        .onGeometryChange(for: CGFloat.self) { proxy in proxy.size.width } action: { width = $0 }
        .accessibilityElement(children: .ignore)
        .accessibilityIdentifier("age-dial")
        .accessibilityLabel(Text("Yaşın"))
        .accessibilityValue(Text(verbatim: "\(age)"))
        .accessibilityAdjustableAction { step($0 == .increment ? 1 : -1) }
    }

    private var centered: Binding<Int?> { Binding<Int?>(get: { age }, set: { if let value = $0 { age = value } }) }

    private func step(_ change: Int) { if OnboardingViewModel.ages.contains(age + change) { age += change } }

    private func number(_ value: Int) -> some View {
        let center = UIScreen.main.bounds.midX, cell = Self.cell
        return Text(verbatim: "\(value)")
            .font(.rounded(22, .heavy))
            .foregroundStyle(value == age ? Color.gold : Color.muted)
            .frame(width: cell, height: Self.height)
            .visualEffect { content, proxy in
                let distance: CGFloat = abs(proxy.frame(in: .global).midX - center) / cell
                let scale: CGFloat = 1 + max(0, 1 - distance) * 0.9, opacity: Double = max(0, 1 - Double(distance) * 0.27)
                return content.scaleEffect(scale).opacity(opacity)
            }
    }
}
