import SwiftUI

@main
struct OpaliaApp: App {
    @State private var app = AppDependencies()

    var body: some Scene {
        WindowGroup {
            RootView(app: app, router: app.router)
                .preferredColorScheme(.dark)
                .tint(.gold)
                .environment(\.locale, .app)
                .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        }
    }
}
