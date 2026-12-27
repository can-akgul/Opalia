import OpaliaCore
import SwiftUI

struct ProfileView: View {
    @State var model: ProfileViewModel
    let router: AppRouter
    @State private var info: Info?

    private enum Info: String, Identifiable {
        case privacy, about
        var id: Self { self }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                OrbImage(look: model.monthLook, size: 104).padding(.top, 18)
                stats
                textures
                PairingCard(model: model, onPour: router.pourToday)
                settings
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 110)
        }
        .scrollIndicators(.hidden)
        .edgeFade(top: 18, bottom: 104)
        .sheet(item: $info) { info in
            InfoSheet(title: info == .privacy ? "Gizlilik" : "Hakkında", lines: info == .privacy ? Self.privacy : Self.about)
                .presentationDetents([.medium, .large])
                .presentationBackground(Color.surfaceBottom)
        }
    }

    // MARK: Seri

    private var stats: some View {
        HStack(spacing: 0) {
            stat(Text("\(model.streak)"), icon: "flame.fill", "gün seri")
            stat(Text("\(model.orbCount)"), icon: nil, "küre")
            stat(Text(verbatim: model.hasRestDay ? "1" : "0"), icon: "moon.zzz.fill", "boş gün hakkı")
        }
    }

    private func stat(_ value: Text, icon: String?, _ label: LocalizedStringKey) -> some View {
        VStack(spacing: 2) {
            HStack(spacing: 5) {
                value.font(.rounded(28, .heavy)).foregroundStyle(Color.ink)
                if let icon { Image(systemName: icon).font(.system(size: 16, weight: .bold)).foregroundStyle(Color.gold) }
            }
            Text(label).font(.rounded(14)).foregroundStyle(Color.muted)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }

    private var textures: some View {
        VStack(spacing: 12) {
            HStack(alignment: .top, spacing: 0) {
                ForEach(OrbTexture.allCases, id: \.self) { texture in
                    let isOpen = model.isUnlocked(texture)
                    VStack(spacing: 5) {
                        OrbImage(look: model.preview(texture), size: 72).opacity(isOpen ? 1 : 0.45)
                            .overlay { if !isOpen { Image(systemName: "lock.fill").font(.system(size: 16, weight: .bold)).foregroundStyle(Color.ink) } }
                        Text(texture.name).font(.rounded(14, .bold)).foregroundStyle(Color.ink)
                        Text(isOpen ? String(localized: "Açıldı") : String(localized: "\(texture.requiredStreak) gün seri")).font(.rounded(13)).foregroundStyle(Color.muted)
                    }
                    .frame(maxWidth: .infinity)
                    .accessibilityElement(children: .combine)
                }
            }
            if let next = model.nextTexture {
                ProgressView(value: next.progress).tint(.gold).accessibilityHidden(true)
                Text("\(next.texture.name) dokusuna \(next.daysLeft) gün").font(.rounded(14)).foregroundStyle(Color.muted)
            }
        }
        .card()
    }

    // MARK: Ayarlar

    private var settings: some View {
        VStack(spacing: 0) {
            HStack {
                rowTitle("Adın")
                TextField("İsteğe bağlı", text: $model.name)
                    .textContentType(.givenName)
                    .autocorrectionDisabled()
                    .submitLabel(.done)
                    .multilineTextAlignment(.trailing)
                    .font(.rounded(16))
                    .foregroundStyle(Color.ink)
                    .accessibilityIdentifier("profile-name")
            }
            .frame(minHeight: 52)
            divider
            Toggle(isOn: $model.isReminderOn) { rowTitle("Hatırlatma", "Günde en fazla bir kez") }.tint(.gold).padding(.vertical, 10)
            if model.isReminderOn {
                DatePicker(selection: $model.reminderTime, displayedComponents: .hourAndMinute) { rowTitle("Saat") }.padding(.bottom, 10)
            }
            divider
            Toggle(isOn: $model.isSoundOn) { rowTitle("Sesler") }.tint(.gold).padding(.vertical, 10)
            divider
            row("İksirlerim", id: "open-potions") { router.showPotions() }
            divider
            row("Gizlilik", detail: "Yalnızca cihazında", id: "privacy") { info = .privacy }
            divider
            row("Hakkında", id: "about") { info = .about }
        }
        .card(vertical: 6)
        .animation(.snappy, value: model.isReminderOn)
    }

    private var divider: some View { Rectangle().fill(Color.hairline).frame(height: 1) }

    private func rowTitle(_ title: LocalizedStringKey, _ detail: LocalizedStringKey? = nil) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(title).font(.rounded(16, .bold)).foregroundStyle(Color.ink)
            if let detail { Text(detail).font(.rounded(13)).foregroundStyle(Color.muted) }
        }
    }

    private func row(_ title: LocalizedStringKey, detail: LocalizedStringKey? = nil, id: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack {
                rowTitle(title)
                Spacer()
                if let detail { Text(detail).font(.rounded(14)).foregroundStyle(Color.muted) }
                Image(systemName: "chevron.right").font(.system(size: 13, weight: .bold)).foregroundStyle(Color.muted)
            }
            .frame(minHeight: 52)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(id)
    }

    private static let privacy: [LocalizedStringKey] = [
        "Kürelerin, notların ve fotoğrafların yalnızca bu telefonda saklanır. Hesap yok, sunucu yok.",
        "Biriyle eşleşirsen ona yalnızca renkler, oranlar, doku ve seçtiğin şarkı gider.",
        "Notlar, fotoğraflar ve duygu adları hiçbir zaman gönderilmez.",
        "Uygulamayı silersen arşivin de silinir.",
    ]
    private static let about: [LocalizedStringKey] = [
        "Gününü anlatan renkleri küreye dök, karıştır ve sakla.",
        "Aynı küre her açılışta aynı deseni gösterir; geçmiş günler değiştirilemez.",
    ]
}

private struct InfoSheet: View {
    let title: LocalizedStringKey
    let lines: [LocalizedStringKey]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text(title).font(.rounded(24, .heavy)).accessibilityAddTraits(.isHeader)
                ForEach(lines.indices, id: \.self) { Text(lines[$0]).font(.rounded(17, .medium)).lineSpacing(3) }
            }
            .foregroundStyle(Color.ink)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(24)
            .padding(.top, 8)
        }
    }
}

extension View {
    /// Profildeki gruplanmış koyu kart.
    func card(vertical: CGFloat = 18) -> some View {
        padding(.horizontal, 16)
            .padding(.vertical, vertical)
            .frame(maxWidth: .infinity)
            .background(.surface, in: RoundedRectangle(cornerRadius: 26))
            .overlay(RoundedRectangle(cornerRadius: 26).strokeBorder(Color.hairline))
    }
}
