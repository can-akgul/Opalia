import SwiftUI

struct LibraryView: View {
    let app: AppDependencies
    @Bindable var router: AppRouter

    var body: some View {
        VStack(spacing: 0) {
            Text("Kütüphane").font(.rounded(30, .heavy)).foregroundStyle(Color.ink)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityAddTraits(.isHeader)
                .padding(.horizontal, 22)
                .padding(.top, 8)
            PillPicker(selection: $router.libraryPage, options: [(.calendar, "Takvim"), (.dome, "Fanus"), (.potions, "İksirler")])
                .padding(.horizontal, 16)
                .padding(.top, 14)
            switch router.libraryPage {
            case .calendar: CalendarView(model: app.makeCalendar(), router: router)
            case .dome: DomeView(model: app.makeDome(), router: router)
            case .potions: PotionsView(store: app.store, sound: app.sound, toaster: app.toaster, router: router)
            }
        }
    }
}
