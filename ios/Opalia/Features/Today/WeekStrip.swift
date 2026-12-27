import OpaliaCore
import SwiftUI

/// Haftanın yedi günü. Kaçırılan gün cezalandırılmaz, sessiz bir nokta olarak kalır.
struct WeekStrip: View {
    let days: [DayKey]
    let today: DayKey
    let record: (DayKey) -> DayRecord?
    let onSelect: (DayKey) -> Void
    let onTodayFrame: (CGRect) -> Void

    var body: some View {
        HStack(spacing: 0) {
            ForEach(days) { day in
                let look = record(day)?.look, isToday = day == today
                Button { onSelect(day) } label: {
                    VStack(spacing: 5) {
                        ZStack {
                            if let look {
                                OrbImage(look: look, size: 36).transition(.scale(scale: 1.35).combined(with: .opacity))
                            } else {
                                Circle().fill(.white.opacity(day > today ? 0.12 : 0.28)).frame(width: 7, height: 7)
                            }
                            if isToday { Circle().strokeBorder(Color.gold, lineWidth: 2).frame(width: 42, height: 42) }
                        }
                        .frame(width: 42, height: 42)
                        .onGeometryChange(for: CGRect.self) { $0.frame(in: .global).insetBy(dx: 3, dy: 3) } action: { if isToday { onTodayFrame($0) } }
                        Text(DayKey.weekdayInitials[day.weekday])
                            .font(.rounded(13, isToday ? .heavy : .semibold))
                            .foregroundStyle(isToday ? Color.ink : .muted)
                    }
                    .frame(maxWidth: .infinity)
                    .contentShape(Rectangle())
                }
                .buttonStyle(PressScaleStyle())
                .disabled(day > today)
                .accessibilityLabel(Text(day.longName))
                .accessibilityValue(look == nil ? Text("Boş") : Text("Küre var"))
            }
        }
        .padding(.horizontal, 12)
    }
}
