import SwiftUI
import WidgetKit

@main
struct OpaliaWidgetBundle: WidgetBundle {
    var body: some Widget {
        DayWidget()
        WeekWidget()
        MonthWidget()
        PairWidget()
    }
}

struct DayWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "day", provider: BoardProvider()) { entry in
            DayFace(entry: entry).onNight(opens: .today)
        }
        .configurationDisplayName("Günün Küresi")
        .description("Bugün döktüğün küre")
        .supportedFamilies([.systemSmall])
    }
}

struct WeekWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "week", provider: BoardProvider()) { entry in
            WeekFace(entry: entry).onNight(opens: .week)
        }
        .configurationDisplayName("Haftanın Küresi")
        .description("Bu haftanın günlerinden doğan küre")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

struct MonthWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "month", provider: BoardProvider()) { entry in
            MonthFace(entry: entry).onNight(opens: .month)
        }
        .configurationDisplayName("Ayın Küreleri")
        .description("Bu ayın takvimi, günlerin küreleriyle")
        .supportedFamilies([.systemSmall])
    }
}

struct PairWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "pair", provider: BoardProvider()) { entry in
            PairFace(entry: entry).onNight(opens: .pair)
        }
        .configurationDisplayName("İkinizin Küresi")
        .description("İkinizin bugünkü küreleri ve onlardan doğan Ortak Küre")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}
