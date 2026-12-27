import SwiftUI

@main
struct OpaliaApp: App {
    @State private var app = LaunchOptions().hostsTests ? nil : AppDependencies()

    var body: some Scene {
        WindowGroup {
            if let app {
                RootView(app: app, router: app.router)
                    .preferredColorScheme(.dark)
                    .tint(.gold)
                    .environment(\.locale, .app)
                    .dynamicTypeSize(...DynamicTypeSize.xxLarge)
            }
        }
    }
}
