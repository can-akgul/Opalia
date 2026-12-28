import OpaliaCore
import SwiftUI
import WidgetKit

struct DayFace: View {
    let entry: BoardEntry

    var body: some View {
        OrbFace(orb: entry.board?.today, empty: entry.board?.empty) {
            if entry.board?.today == nil {
                Text("Küreni doldur").foregroundStyle(Color.gold)
            } else {
                Text(verbatim: entry.day.dayAndMonth)
            }
        }
    }
}

struct WeekFace: View {
    let entry: BoardEntry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        let week = entry.board?.week, empty = entry.board?.empty
        if family == .systemMedium {
            HStack(spacing: 16) {
                OrbPicture(data: week?.orb, empty: empty).frame(maxWidth: 96)
                VStack(alignment: .leading, spacing: 10) {
                    VStack(alignment: .leading, spacing: 1) {
                        Text("Haftanın Küresi").font(.rounded(17, .heavy)).foregroundStyle(Color.ink)
                        Group {
                            if let count = week?.dayCount { Text("\(count) gün") } else { Text("Henüz küre yok") }
                        }
                        .font(.rounded(13))
                        .foregroundStyle(Color.muted)
                    }
                    days
                }
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            }
        } else {
            OrbFace(orb: week?.orb, empty: empty) { Text("Haftanın Küresi") }
        }
    }

    /// Yedi gün; boş gün uygulamadaki gibi soluk bir nokta, bugünün altında altın nokta.
    private var days: some View {
        HStack(spacing: 4) {
            ForEach(0..<7, id: \.self) { index in
                VStack(spacing: 4) {
                    if let orb = entry.board?.weekDays[index] {
                        OrbPicture(data: orb, empty: nil)
                    } else {
                        Color.clear.aspectRatio(1, contentMode: .fit).overlay { Circle().fill(.white.opacity(0.16)).frame(width: 6, height: 6) }
                    }
                    Circle().fill(Color.gold).frame(width: 4, height: 4).opacity(index == entry.day.weekday ? 1 : 0)
                }
            }
        }
        .accessibilityHidden(true)
    }
}

/// Uygulamadaki takvim yaprağının küçüğü: dolu gün küre, boş gün sayı, bugün altın halka.
struct MonthFace: View {
    let entry: BoardEntry

    var body: some View {
        let month = entry.day.monthKey, cells = month.gridDays
        VStack(alignment: .leading, spacing: 5) {
            Text(verbatim: month.name).font(.rounded(14, .heavy)).foregroundStyle(Color.ink).lineLimit(1)
            VStack(spacing: 2) {
                ForEach(0..<cells.count / 7, id: \.self) { row in
                    HStack(spacing: 2) {
                        ForEach(cells[row * 7..<row * 7 + 7]) { day in
                            cell(day.monthKey == month ? day : nil).frame(maxWidth: .infinity, maxHeight: .infinity)
                        }
                    }
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("\(month.name), \(entry.board?.monthDays.compactMap { $0 }.count ?? 0) gün"))
    }

    /// Komşu ayın günleri boş bırakılır.
    @ViewBuilder private func cell(_ day: DayKey?) -> some View {
        if let day {
            let isToday = day == entry.day
            ZStack {
                if let orb = entry.board?.monthDays[day.day - 1] {
                    OrbPicture(data: orb, empty: nil).padding(isToday ? 2 : 0)
                } else {
                    Text(verbatim: "\(day.day)")
                        .font(.rounded(10, .bold))
                        .foregroundStyle(isToday ? Color.ink : Color.muted.opacity(day > entry.day ? 0.45 : 0.9))
                        .minimumScaleFactor(0.7)
                }
                if isToday { Circle().strokeBorder(Color.gold, lineWidth: 1.5) }
            }
            .aspectRatio(1, contentMode: .fit)
        } else {
            Color.clear
        }
    }
}

/// Sen ve partnerin. İkiniz de doldurunca küçük boyda yalnızca Ortak Küre, orta boyda üçü birden görünür.
struct PairFace: View {
    let entry: BoardEntry
    @Environment(\.widgetFamily) private var family

    private var pair: WidgetBoard<Data>.Pair? {
        if case let .paired(pair) = entry.board?.pairing { return pair }
        return nil
    }

    private var title: LocalizedStringKey {
        switch entry.board?.pairing {
        case nil: "İkinizin Küresi"
        case .unavailable: "Eşleşme yakında"
        case .unpaired: "Biriyle eşleş"
        case let .paired(pair):
            switch (pair.mine != nil, pair.partner != nil) {
            case (true, true): "Ortak Küre doğdu"
            case (true, false): "Partnerin bekleniyor"
            case (false, true): "Partnerin doldurdu"
            case (false, false): "İlk küreyi kim dökecek?"
            }
        }
    }

    var body: some View {
        if family == .systemMedium {
            VStack(spacing: 8) {
                GeometryReader { proxy in
                    let name: CGFloat = 20, side = min(proxy.size.height - name, proxy.size.width / 3.1)
                    HStack(alignment: .bottom, spacing: 0) {
                        named("Sen") { orb(pair?.mine, side * 0.84) }
                        if let shared = pair?.shared { named("Ortak") { orb(shared, side) } }
                        named("Partnerin") { partner(side * 0.84) }
                    }
                    .frame(width: proxy.size.width, height: proxy.size.height)
                }
                // Üç küre yan yanayken adları yeter.
                if pair?.shared == nil { caption }
            }
        } else if let shared = pair?.shared {
            OrbFace(orb: shared, empty: entry.board?.empty) { Text(title) }
        } else {
            VStack(spacing: 6) {
                GeometryReader { proxy in
                    let side = min(proxy.size.height, proxy.size.width * 0.52)
                    HStack(spacing: -side * 0.08) {
                        orb(pair?.mine, side)
                        partner(side)
                    }
                    .frame(width: proxy.size.width, height: proxy.size.height)
                }
                caption
            }
        }
    }

    private var caption: some View {
        Text(title)
            .font(.rounded(14, .bold))
            .foregroundStyle(Color.ink)
            .multilineTextAlignment(.center)
            .lineLimit(2)
            .minimumScaleFactor(0.75)
    }

    private func orb(_ data: Data?, _ side: CGFloat) -> some View {
        OrbPicture(data: data, empty: entry.board?.empty).frame(width: max(0, side), height: max(0, side))
    }

    private func partner(_ side: CGFloat) -> some View {
        orb(pair?.partner, side).veiled(pair?.isVeiled == true, size: max(0, side))
    }

    private func named(_ name: LocalizedStringKey, @ViewBuilder _ orb: () -> some View) -> some View {
        VStack(spacing: 3) {
            orb()
            Text(name).font(.rounded(12, .bold)).foregroundStyle(Color.muted).lineLimit(1)
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: Ortak parçalar

/// Büyük bir küre ve altında tek satır yazı.
private struct OrbFace<Caption: View>: View {
    let orb: Data?
    let empty: Data?
    @ViewBuilder let caption: Caption

    var body: some View {
        VStack(spacing: 6) {
            OrbPicture(data: orb, empty: empty).frame(maxWidth: .infinity, maxHeight: .infinity)
            caption
                .font(.rounded(14, .bold))
                .foregroundStyle(Color.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .accessibilityElement(children: .combine)
    }
}

/// Uygulamanın çizdiği küre. Dosya henüz yoksa yerinde sade bir cam durur.
private struct OrbPicture: View {
    let data: Data?
    let empty: Data?

    var body: some View {
        Group {
            if let data = data ?? empty, let image = UIImage(data: data) {
                Image(uiImage: image).resizable().inFullColor()
            } else {
                Circle()
                    .fill(RadialGradient(colors: [.white.opacity(0.22), .white.opacity(0.05)], center: UnitPoint(x: 0.34, y: 0.26), startRadius: 0, endRadius: 90))
                    .overlay(Circle().strokeBorder(.white.opacity(0.28)))
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityHidden(true)
    }
}

private extension Image {
    /// Renklendirilmiş ana ekranda da küre kendi renginde kalır.
    @ViewBuilder func inFullColor() -> some View {
        if #available(iOS 18.0, *) { widgetAccentedRenderingMode(.fullColor) } else { self }
    }
}

extension View {
    /// Gece zemini ve dokununca açılan yer.
    func onNight(opens link: AppLink) -> some View {
        environment(\.locale, .app)
            .widgetURL(link.url)
            .containerBackground(for: .widget) { NightBackground() }
    }
}

private struct NightBackground: View {
    var body: some View {
        Canvas { context, size in
            for star in NightSky.stars(width: size.width, height: size.height) {
                let frame = CGRect(x: star.x * size.width - star.radius, y: star.y * size.height - star.radius, width: star.radius * 2, height: star.radius * 2)
                context.fill(Path(ellipseIn: frame), with: .color(.white.opacity(star.opacity)))
            }
        }
        .background(Color.night)
    }
}
