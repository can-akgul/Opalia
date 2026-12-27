import OpaliaCore
import SwiftUI

/// Eşleşmenin tüm halleri. Partnerin küresi, kendi küreni doldurana kadar sisli kalır.
struct PairingCard: View {
    let model: ProfileViewModel
    let onPour: () -> Void
    @State private var code = ""
    @State private var isEnteringCode = false

    var body: some View {
        VStack(spacing: 14) {
            switch model.pairingState {
            case .unavailable:
                title("Eşleşme yakında", "Kürelerinizi yalnızca ikiniz göreceksiniz. Bu bölüm henüz açık değil.")
            case let .unpaired(code):
                invite(code)
            case let .paired(pair):
                duo(pair)
            }
        }
        .card()
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("pairing-card")
    }

    private func title(_ title: LocalizedStringKey, _ detail: LocalizedStringKey) -> some View {
        VStack(spacing: 4) {
            Text(title).font(.rounded(19, .heavy)).foregroundStyle(Color.ink)
            Text(detail).font(.rounded(15)).foregroundStyle(Color.muted)
        }
        .multilineTextAlignment(.center)
    }

    // MARK: Davet

    @ViewBuilder private func invite(_ own: String) -> some View {
        title("Biriyle eşleş", "Kürelerinizi yalnızca ikiniz görürsünüz")
        Text(verbatim: own).font(.rounded(28, .heavy)).kerning(2).foregroundStyle(Color.gold).textSelection(.enabled)
            .accessibilityLabel(Text("Davet kodun")).accessibilityValue(Text(verbatim: own))
        ShareLink(item: String(localized: "Benimle \(Brand.name) üzerinde eşleş. Kodum: \(own)")) { Text("Davet et") }.buttonStyle(GoldButtonStyle())
        if isEnteringCode {
            HStack(spacing: 10) {
                TextField("Partnerinin kodu", text: $code)
                    .textInputAutocapitalization(.characters)
                    .autocorrectionDisabled()
                    .font(.rounded(16))
                    .padding(13)
                    .background(Color.field, in: RoundedRectangle(cornerRadius: 18))
                Button("Eşleş") { model.join(code: code) }.buttonStyle(QuietButtonStyle()).disabled(code.count < 6)
            }
        } else {
            Button("Kod gir") { withAnimation(.snappy) { isEnteringCode = true } }.buttonStyle(QuietButtonStyle(fillsWidth: true))
        }
    }

    // MARK: Eşleşmiş

    @ViewBuilder private func duo(_ pair: PairingState.Pair) -> some View {
        let mine = model.todayRecord, partner = pair.partnerToday
        let shared = mine.flatMap { mine in partner.flatMap { SharedOrb.look(mine: mine, partner: $0) } }
        switch (mine != nil, partner != nil) {
        case (true, true): title("Ortak Küre doğdu", "Birlikte \(pair.dayCount). gün, \(pair.sharedStreak) gün ortak seri")
        case (true, false): title("Partnerin bekleniyor", "Birlikte \(pair.dayCount). gün, \(pair.sharedStreak) gün ortak seri")
        case (false, true): title("Partnerin doldurdu", "Görmek için seninkini tamamla")
        case (false, false): title("İlk küreyi kim dökecek?", "Birlikte \(pair.dayCount). gün, \(pair.sharedStreak) gün ortak seri")
        }
        HStack(alignment: .center, spacing: 0) {
            orb(mine?.look, size: 92, label: "Sen")
            if let shared { orb(shared, size: 124, label: "Ortak") }
            orb(partner?.look, size: 92, label: "Partnerin", isVeiled: mine == nil && partner != nil)
        }
        if mine == nil {
            Button("Küreni doldur", action: onPour).buttonStyle(GoldButtonStyle())
        } else if partner == nil {
            Button(model.hasSentLight ? "Işığın yola çıktı" : "Işık gönder") { model.sendLight() }.buttonStyle(GoldButtonStyle()).disabled(model.hasSentLight)
        }
    }

    private func orb(_ look: OrbLook?, size: CGFloat, label: LocalizedStringKey, isVeiled: Bool = false) -> some View {
        VStack(spacing: 6) {
            OrbImage(look: look, size: size)
                .blur(radius: isVeiled ? 13 : 0)
                .saturation(isVeiled ? 0.75 : 1)
                .overlay { if isVeiled { mist(size) } }
                .clipShape(Circle())
            Text(label).font(.rounded(14, .bold)).foregroundStyle(Color.muted)
        }
        .frame(maxWidth: .infinity)
    }

    /// Buzlu cam: rengi sezdirir, deseni göstermez.
    private func mist(_ size: CGFloat) -> some View {
        Circle()
            .fill(RadialGradient(colors: [.white.opacity(0.62), Color(HexColor(0xDEE4EE)).opacity(0.30), Color(HexColor(0xB4BCCC)).opacity(0.26)],
                                 center: UnitPoint(x: 0.34, y: 0.26), startRadius: 0, endRadius: size * 0.75))
            .overlay(Circle().strokeBorder(.white.opacity(0.5), lineWidth: 1.5))
    }
}
