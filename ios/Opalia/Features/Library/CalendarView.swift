import OpaliaCore
import SwiftUI

struct CalendarView: View {
    @State var model: CalendarViewModel
    let router: AppRouter
    @State private var turn: Turn?
    @Environment(\.displayScale) private var scale

    private enum Turn { case started, refused }

    var body: some View {
        GeometryReader { proxy in
            let size = CGSize(width: min(proxy.size.width - 40, 360), height: max(290, min(440, proxy.size.height - 40 - 128 - 92)))
            VStack(spacing: 0) {
                calendar(size).padding(.top, 36)
                summaries.padding(.top, 28)
                Spacer(minLength: 0)
            }
            .frame(maxWidth: .infinity)
        }
    }

    // MARK: Takvim

    private func calendar(_ size: CGSize) -> some View {
        ZStack(alignment: .top) {
            ForEach([2, 1], id: \.self) { layer in // alttaki yaprakların kenarı
                RoundedRectangle(cornerRadius: 24).fill(Color(HexColor(layer == 1 ? 0x1A181B : 0x121113)))
                    .frame(width: size.width - CGFloat(layer) * 10, height: 60).offset(y: size.height - 60 + CGFloat(layer) * 5.5)
            }
            CalendarPage(month: model.month, journal: model.journal, today: model.today, size: size) { router.open($0) }
                .overlay { RoundedRectangle(cornerRadius: 22).fill(.black.opacity(model.isFlipping ? 0.22 : 0)).animation(.easeOut(duration: 0.6), value: model.isFlipping).allowsHitTesting(false) }
                .overlay(alignment: .topTrailing) { arrows(size) }
        }
        .frame(width: size.width, height: size.height)
        .shadow(color: .black.opacity(0.6), radius: 24, y: 20)
        .overlay { curl(size) }
        .overlay(alignment: .top) { CalendarRings(width: size.width).offset(y: -14) }
        .simultaneousGesture(flipGesture(size))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("calendar")
    }

    @ViewBuilder private func curl(_ size: CGSize) -> some View {
        if model.isFlipping {
            // Yaprak dönerken takvimin dışına taşar.
            let margin = CGSize(width: 60, height: 330)
            MetalCanvas(framesPerSecond: 120) { frame, encoder in
                model.curl.pageFrame = CGRect(origin: CGPoint(x: margin.width, y: margin.height), size: size)
                model.curl.render(frame, encoder)
            }
            .frame(width: size.width + margin.width * 2, height: size.height + margin.height * 2)
            .allowsHitTesting(false)
        }
    }

    private func arrows(_ size: CGSize) -> some View {
        HStack(spacing: 0) {
            ForEach([-1, 1], id: \.self) { direction in
                Button { model.turn(direction) { page($0, size) } } label: {
                    Image(systemName: direction < 0 ? "chevron.left" : "chevron.right").font(.system(size: 17, weight: .bold)).foregroundStyle(Color.ink).frame(width: 44, height: 44)
                }
                .buttonStyle(PressScaleStyle())
                .disabled(!model.canTurn(direction))
                .accessibilityLabel(Text(direction < 0 ? "Önceki ay" : "Sonraki ay"))
                .accessibilityIdentifier(direction < 0 ? "previous-month" : "next-month")
            }
        }
        .padding(.top, 24)
        .padding(.trailing, 8)
    }

    private func page(_ month: MonthKey, _ size: CGSize) -> CGImage? {
        let renderer = ImageRenderer(content: CalendarPage(month: month, journal: model.journal, today: model.today, size: size, onSelect: nil)
            .environment(\.displayScale, scale).environment(\.colorScheme, .dark))
        renderer.scale = scale
        return renderer.cgImage
    }

    /// Yukarı ya da sola çekmek sonraki aya, tersi önceki aya çevirir.
    private func flipGesture(_ size: CGSize) -> some Gesture {
        func amount(_ value: DragGesture.Value) -> CGFloat { abs(value.translation.height) > abs(value.translation.width) ? -value.translation.height : -value.translation.width }
        return DragGesture(minimumDistance: 12)
            .onChanged { value in
                let amount = amount(value)
                if turn == nil { turn = model.beginTurn(amount > 0 ? 1 : -1) { page($0, size) } ? .started : .refused }
                if turn == .started { model.drag(min(1, Double(abs(amount)) / 280)) }
            }
            .onEnded { value in
                if turn == .started { model.endTurn(completed: abs(amount(value)) > 60, duration: 0.7) }
                turn = nil
            }
    }

    // MARK: Özetler

    private var summaries: some View {
        VStack(spacing: 18) {
            HStack(spacing: 14) {
                summary(model.weekSummary, title: "Haftanın Küresi", id: "week-summary")
                summary(model.monthSummary, title: "Ayın Küresi", id: "month-summary")
            }
            summary(model.yearSummary, title: "Yılın Küresi", id: "year-summary")
        }
        .padding(.horizontal, 20)
    }

    private func summary(_ item: PeriodSummary?, title: LocalizedStringKey, id: String) -> some View {
        Button { router.summary = item } label: {
            HStack(spacing: 12) {
                OrbImage(look: item?.summary.look, size: 72)
                VStack(alignment: .leading, spacing: 3) {
                    Text(title).font(.rounded(15, .heavy)).foregroundStyle(Color.ink).multilineTextAlignment(.leading)
                    Text("\(item?.summary.dayCount ?? 0) gün").font(.rounded(13)).foregroundStyle(Color.muted)
                }
                Spacer(minLength: 0)
            }
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressScaleStyle())
        .disabled(item == nil)
        .accessibilityIdentifier(id)
    }
}

/// Bir ayın yaprağı. `onSelect` yoksa yalnızca görüntü olarak çizilir.
struct CalendarPage: View {
    let month: MonthKey
    let journal: Journal
    let today: DayKey
    let size: CGSize
    let onSelect: ((DayKey) -> Void)?

    var body: some View {
        let days = month.gridDays, rows = days.count / 7, cell = CGSize(width: (size.width - 24) / 7, height: (size.height - 104) / CGFloat(rows))
        VStack(spacing: 0) {
            HStack(spacing: 7) {
                Text(month.name).font(.rounded(21, .heavy)).foregroundStyle(Color.ink)
                Text(verbatim: String(month.year)).font(.rounded(21, .semibold)).foregroundStyle(Color.muted)
                Spacer()
            }
            .padding(.horizontal, 8)
            .frame(height: 44)
            .padding(.top, 24)
            .accessibilityAddTraits(.isHeader)
            HStack(spacing: 0) {
                ForEach(0..<7, id: \.self) { Text(DayKey.weekdayInitials[$0]).font(.rounded(13, .bold)).foregroundStyle(Color.muted).frame(width: cell.width) }
            }
            .frame(height: 28)
            ForEach(0..<rows, id: \.self) { row in
                HStack(spacing: 0) {
                    ForEach(days[row * 7..<row * 7 + 7]) { day in
                        if let onSelect, day.monthKey == month, day <= today {
                            Button { onSelect(day) } label: { dayCell(day, cell).contentShape(Rectangle()) }
                                .buttonStyle(PressScaleStyle())
                                .accessibilityLabel(Text(day.longName))
                                .accessibilityValue(journal[day] == nil ? Text("Boş") : Text("Küre var"))
                                .accessibilityIdentifier("day-\(day)")
                        } else {
                            dayCell(day, cell).accessibilityHidden(true)
                        }
                    }
                }
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 12)
        .frame(width: size.width, height: size.height)
        .background { RoundedRectangle(cornerRadius: 22).fill(.surface) }
        .overlay { RoundedRectangle(cornerRadius: 22).strokeBorder(.white.opacity(0.10)) }
    }

    private func dayCell(_ day: DayKey, _ cell: CGSize) -> some View {
        let isToday = day == today, orbSize = min(42, cell.height - 6, cell.width - 4)
        return ZStack {
            if day.monthKey == month, let record = journal[day] {
                OrbImage(look: record.look, size: orbSize)
                    .shadow(color: .black.opacity(0.5), radius: 3, y: 3)
                    .overlay(alignment: .bottomTrailing) {
                        Text(verbatim: "\(day.day)").font(.rounded(11.5, .heavy)).foregroundStyle(isToday ? Color.night : .ink)
                            .padding(.horizontal, 4).frame(minWidth: 16, minHeight: 15)
                            .background(isToday ? Color.gold : Color(HexColor(0x141315)), in: Capsule())
                            .offset(x: 4, y: 1)
                    }
            } else {
                Text(verbatim: "\(day.day)").font(.rounded(15, .bold))
                    .foregroundStyle(day.monthKey != month ? Color.muted.opacity(0.4) : day > today ? Color.muted.opacity(0.7) : .ink)
                if isToday { Circle().strokeBorder(Color.gold, lineWidth: 2.5).frame(width: 36, height: 36) }
            }
        }
        .frame(width: cell.width, height: cell.height)
    }
}

private struct CalendarRings: View {
    let width: CGFloat

    var body: some View {
        HStack(spacing: 0) {
            ForEach(0..<11, id: \.self) { _ in
                Capsule()
                    .fill(LinearGradient(colors: [Color(HexColor(0x5E4A26)), Color(HexColor(0xF3DCA4)), Color(HexColor(0xB98F47)), Color(HexColor(0x4D3A1A))], startPoint: .leading, endPoint: .trailing))
                    .frame(width: 9, height: 30)
                    .shadow(color: .black.opacity(0.4), radius: 2, y: 3)
                    .frame(maxWidth: .infinity)
            }
        }
        .padding(.horizontal, 14)
        .frame(width: width)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
