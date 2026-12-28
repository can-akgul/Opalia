import OpaliaCore
import SwiftUI

/// Gökyüzü, sekmeler ve üstlerinde açılan panel, özet ve bilgi satırı.
struct RootView: View {
    let app: AppDependencies
    @Bindable var router: AppRouter
    @State private var screen = Screen(height: 852, bottomInset: 34)
    @Environment(\.scenePhase) private var phase

    private struct Screen: Equatable {
        var height: CGFloat
        var bottomInset: CGFloat

        /// Panel ekranın yarısını, kısa telefonlarda biraz fazlasını kaplar.
        var panelFraction: CGFloat { height < 700 ? 0.58 : 0.5 }
        var panelTop: CGFloat { height * (1 - panelFraction) }
        var panelHeight: CGFloat { height * panelFraction - bottomInset }
    }

    var body: some View {
        tabs
            .background { NightSkyView() }
            .ignoresSafeArea(.keyboard)
            .accessibilityHidden(router.panel != nil || router.summary != nil || app.onboarding.isAsking)
            .overlay { if app.onboarding.isAsking { WelcomeView(model: app.onboarding).transition(.opacity) } }
            .onAppear { app.onboarding.resume() }
            .panel(item: $router.panel, dims: !isOverToday && router.panel != .palettes) { panel($0).id($0) }
            .overlay { summary }
            .overlay { ToastOverlay(toaster: app.toaster) }
            .onGeometryChange(for: Screen.self) { proxy in
                Screen(height: proxy.frame(in: .global).maxY + proxy.safeAreaInsets.bottom, bottomInset: proxy.safeAreaInsets.bottom)
            } action: { next in
                // Klavye açılınca alt boşluk büyür; panelin ölçüsü değişmemeli.
                guard next.bottomInset < 100 else { return }
                screen = next
                router.panelTop = next.panelTop
            }
            .onChange(of: app.store.todayRecord) { app.today.syncWithStore() }
            .onChange(of: app.store.today) { router.panel = nil }
            .onChange(of: router.isPourRequested, initial: true) { _, isRequested in
                guard isRequested else { return }
                router.isPourRequested = false
                app.today.refreshDay()
                app.today.startPouring()
            }
            .onChange(of: phase) { _, phase in
                if phase == .active {
                    app.today.refreshDay()
                    app.widgets.refresh()
                }
                if phase == .inactive { app.today.resignActive() }
                if phase == .background { app.today.enterBackground() }
            }
            .task { app.widgets.refresh() }
            .onOpenURL { url in
                // İlk açılış soruları bitmeden widget yönlendirmez.
                if let link = AppLink(url: url), !app.onboarding.isAsking, !app.onboarding.isGuiding { router.open(link) }
            }
            .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged).receive(on: RunLoop.main)) { _ in app.today.refreshDay() }
    }

    // MARK: Sekmeler

    private var tabs: some View {
        ZStack {
            switch router.tab {
            case .library:
                LibraryView(app: app, router: router).transition(.opacity)
            case .today:
                TodayView(model: app.today, onboarding: app.onboarding, router: router, recap: app.recap, isPaired: pair != nil, partnerIsWaiting: pair?.partnerToday != nil && app.store.todayRecord == nil).transition(.opacity)
            case .profile:
                ProfileView(model: app.makeProfile(), router: router).transition(.opacity)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .overlay(alignment: .bottom) {
            if router.tab != .today || (app.today.phase != .pouring && !app.onboarding.isAsking) {
                TabBar(selection: $router.tab).transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
    }

    private var pair: PairingState.Pair? {
        if case let .paired(pair) = app.pairing.state { return pair }
        return nil
    }

    // MARK: Üst katmanlar

    /// Bugünün paneli açıkken küre arkada görünür kalır, ekran kararmaz.
    private var isOverToday: Bool { router.tab == .today && router.panel == .day(app.store.today) }

    @ViewBuilder private func panel(_ item: AppRouter.Panel) -> some View {
        switch item {
        case let .day(day):
            DayPanel(model: app.makeDayPanel(day), showsHero: !isOverToday, height: screen.panelHeight, onPour: router.pourToday) { router.panel = nil }
        case let .potion(id):
            PotionEditor(model: app.makePotionEditor(id)) { router.panel = nil }
        case .palettes:
            PalettePanel(model: app.makePotionShelf()) { router.panel = nil }
        }
    }

    private var summary: some View {
        ZStack {
            if let item = router.summary {
                SummaryView(summary: item, sound: app.sound, haptics: app.haptics) { router.summary = nil }.transition(.opacity)
            }
        }
        .animation(.easeOut(duration: 0.3), value: router.summary)
    }
}

private struct TabBar: View {
    @Binding var selection: AppRouter.Tab

    var body: some View {
        SlidingPicker(selection: $selection, options: [.library, .today, .profile], spacing: 4, tint: .gold, capsule: .field, identifier: Self.identifier) { tab in
            let face = Self.face(tab)
            VStack(spacing: 3) {
                Image(systemName: face.icon).font(.system(size: 19, weight: .semibold)).frame(height: 22)
                Text(face.title).font(.rounded(11.5, .bold)).lineLimit(1).minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity, minHeight: 52)
        }
        .padding(5)
        .background(.surface, in: Capsule())
        .overlay(Capsule().strokeBorder(.white.opacity(0.12)).allowsHitTesting(false))
        .shadow(color: .black.opacity(0.5), radius: 16, y: 8)
        .padding(.horizontal, 40)
        .padding(.bottom, 6)
    }

    private static func face(_ tab: AppRouter.Tab) -> (title: LocalizedStringKey, icon: String) {
        switch tab {
        case .library: ("Kütüphane", "books.vertical.fill")
        case .today: ("Bugün", "circle.circle.fill")
        case .profile: ("Profil", "person.fill")
        }
    }

    private static func identifier(_ tab: AppRouter.Tab) -> String {
        switch tab {
        case .library: "tab-library"
        case .today: "tab-today"
        case .profile: "tab-profile"
        }
    }
}
