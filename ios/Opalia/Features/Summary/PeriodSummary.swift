import OpaliaCore

/// Haftanın ya da ayın küresi ve onu oluşturan günler.
struct PeriodSummary: Identifiable, Equatable {
    enum Kind { case week, month }

    let kind: Kind
    let period: String
    let summary: OrbSummary
    let looks: [OrbLook]

    var id: String { period }
    var title: String { kind == .week ? String(localized: "Haftanın Küresi") : String(localized: "Ayın Küresi") }
}
