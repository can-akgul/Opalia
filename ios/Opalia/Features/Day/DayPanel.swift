import OpaliaCore
import PhotosUI
import SwiftUI

struct DayPanel: View {
    @State var model: DayPanelViewModel
    /// Bugün ekranında küre zaten arkada görünür; diğer yerlerde panelin tepesinden taşar.
    let showsHero: Bool
    let height: CGFloat
    let onPour: () -> Void
    let onClose: () -> Void

    @State private var pickedPhoto: PhotosPickerItem?
    @FocusState private var isWriting: Bool

    var body: some View {
        Panel(height: height, hero: hero, close: close) {
            if let record = model.record {
                VStack(alignment: .leading, spacing: 14) {
                    header
                    switch model.mode {
                    case .reading: reading(record)
                    case .editing: editing(record)
                    case .texture: textures(record)
                    case .music: music(record)
                    case .confirmingDelete: confirmation
                    }
                }
                .padding(.top, showsHero && model.mode == .reading ? 38 : 0) // taşan kürenin altı
            }
        }
        .onChange(of: pickedPhoto) { _, item in
            guard let item else { return }
            Task { await model.importPhoto(item); pickedPhoto = nil }
        }
    }

    private func close() {
        isWriting = false
        model.close()
        onClose()
    }

    private var hero: AnyView? {
        guard showsHero, model.mode == .reading, let look = model.record?.look else { return nil }
        return AnyView(OrbImage(look: look, size: 128).shadow(color: .black.opacity(0.5), radius: 14, y: 10).offset(y: -76))
    }

    // MARK: Başlık

    @ViewBuilder private var header: some View {
        HStack(spacing: 8) {
            switch model.mode {
            case .reading, .confirmingDelete:
                VStack(alignment: .leading, spacing: 2) {
                    Text(model.day.longName).font(.rounded(20, .heavy)).lineLimit(1).minimumScaleFactor(0.7)
                    if !model.isToday {
                        Label("Salt okunur", systemImage: "lock.fill").font(.rounded(13)).foregroundStyle(Color.muted).labelStyle(.titleAndIcon)
                    }
                }
                .accessibilityAddTraits(.isHeader)
                Spacer(minLength: 4)
                if model.isToday { RoundButton(icon: "pencil", label: "Düzenle") { model.show(.editing) }.accessibilityIdentifier("edit-day") }
                RoundButton(icon: "trash", label: "Küreyi sil", tint: .coralText) { model.show(.confirmingDelete) }.accessibilityIdentifier("delete-day")
                RoundButton(icon: "xmark", label: "Kapat", action: close).accessibilityIdentifier("close-panel")
            case .editing:
                Text("Düzenle").font(.rounded(20, .heavy)).accessibilityAddTraits(.isHeader)
                Spacer()
                Button("Bitti") { isWriting = false; model.show(.reading) }
                    .buttonStyle(QuietButtonStyle(tint: .field))
                    .accessibilityIdentifier("done-editing")
            case .texture, .music:
                Button { model.show(.editing) } label: {
                    Label(model.mode == .texture ? "Doku" : "Müzik", systemImage: "chevron.left").font(.rounded(20, .heavy)).frame(minHeight: 44)
                }
                .buttonStyle(.plain)
                Spacer()
            }
        }
        .foregroundStyle(Color.ink)
    }

    // MARK: Salt okunur

    private func reading(_ record: DayRecord) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                MixTags(mix: record.look.mix)
                if !record.note.isEmpty {
                    Text(record.note).font(.rounded(17, .medium)).lineSpacing(4).foregroundStyle(Color.ink).textSelection(.enabled)
                }
                if let music = record.music { MusicRow(music: music, isPlaying: isPlaying(music)) { model.playPause($0) } }
                if let photo = model.photo {
                    Image(uiImage: photo).resizable().scaledToFit().clipShape(RoundedRectangle(cornerRadius: 20)).accessibilityLabel(Text("Günün fotoğrafı"))
                }
                if !record.hasDetails {
                    Text(model.isToday ? "Not, müzik ya da fotoğraf eklemek için kaleme dokun." : "Bu güne not eklenmemiş.")
                        .font(.rounded(15)).foregroundStyle(Color.muted)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.bottom, 24)
        }
        .scrollIndicators(.hidden)
    }

    private func isPlaying(_ music: DayMusic) -> Bool {
        if case let .ambience(ambience) = music { return model.playingAmbience == ambience }
        return false
    }

    // MARK: Düzenleme

    private func editing(_ record: DayRecord) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            MixTags(mix: record.look.mix, onRemove: record.look.mix.count > 1 ? { model.removeColor(at: $0) } : nil)
            TextField("Bugün neler oldu?", text: $model.note, axis: .vertical)
                .focused($isWriting)
                .font(.rounded(16))
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .padding(14)
                .background(Color.field, in: RoundedRectangle(cornerRadius: 18))
                .contentShape(Rectangle())
                .onTapGesture { isWriting = true }
                .frame(minHeight: 70)
                .accessibilityIdentifier("note")
            HStack(spacing: 8) {
                Tile(title: "Döküm", icon: "drop") { close(); onPour() }
                Tile(title: "Doku", icon: "circle.hexagongrid") { model.show(.texture) }
                Tile(title: "Müzik", icon: "music.note", isOn: record.music != nil) { model.show(.music) }
                if model.photo != nil {
                    Tile(title: "Kaldır", icon: "photo", isOn: true, image: model.photo) { model.removePhoto() }
                } else {
                    PhotosPicker(selection: $pickedPhoto, matching: .images) { TileLabel(title: "Fotoğraf", icon: "photo") }.buttonStyle(PressScaleStyle())
                }
            }
            .padding(.bottom, 12)
        }
        .onAppear { if record.note.isEmpty { isWriting = true } }
    }

    private func textures(_ record: DayRecord) -> some View {
        HStack(alignment: .top, spacing: 8) {
            ForEach(OrbTexture.allCases, id: \.self) { texture in
                let isOpen = model.isUnlocked(texture)
                Button { model.setTexture(texture) } label: {
                    VStack(spacing: 6) {
                        OrbImage(look: OrbLook(seed: record.look.seed, warp: record.look.warp, mix: record.look.mix, texture: texture), size: 88).opacity(isOpen ? 1 : 0.5)
                        Text(texture.name).font(.rounded(14, .bold)).foregroundStyle(Color.ink)
                        Text(isOpen ? " " : String(localized: "\(texture.requiredStreak) gün seri")).font(.rounded(13)).foregroundStyle(Color.muted)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(record.look.texture == texture ? Color.field : .clear, in: RoundedRectangle(cornerRadius: 20))
                }
                .buttonStyle(PressScaleStyle())
                .disabled(!isOpen)
                .accessibilityAddTraits(record.look.texture == texture ? .isSelected : [])
            }
        }
    }

    private func music(_ record: DayRecord) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            FlowLayout {
                ForEach(Ambience.allCases, id: \.self) { ambience in
                    Chip(title: Text(ambience.name), isOn: record.music == .ambience(ambience)) { model.toggleAmbience(ambience) }
                }
            }
            TextField("ya da şarkı bağlantısı yapıştır", text: $model.link)
                .keyboardType(.URL)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .font(.rounded(16))
                .padding(14)
                .background(Color.field, in: RoundedRectangle(cornerRadius: 18))
        }
    }

    // MARK: Silme

    private var confirmation: some View {
        VStack(spacing: 18) {
            Text(model.isToday ? "Not, müzik ve fotoğraf da silinir. Gün bitmeden yeni bir küre dökebilirsin." : "Bu gün yeniden doldurulamaz.")
                .font(.rounded(16)).foregroundStyle(Color.muted).multilineTextAlignment(.center)
            HStack(spacing: 10) {
                Button("Vazgeç") { model.show(.reading) }.buttonStyle(QuietButtonStyle(fillsWidth: true))
                Button("Kalıcı olarak sil") { model.delete(); close() }.buttonStyle(QuietButtonStyle(tint: .coral, fillsWidth: true)).accessibilityIdentifier("confirm-delete")
            }
        }
        .padding(.top, 20)
        .frame(maxWidth: .infinity)
    }
}

/// Günün renkleri. Düzenlerken her rengin yanında çıkarma işareti görünür.
struct MixTags: View {
    let mix: [ColorShare]
    var onRemove: ((Int) -> Void)?

    var body: some View {
        let percents = mix.percents
        FlowLayout(spacing: 7, lineSpacing: 7) {
            ForEach(Array(mix.enumerated()), id: \.element.id) { index, share in
                let label = "\(share.name) \(percents[index].percentText)"
                if let onRemove {
                    Button { onRemove(index) } label: { tag(label, share.color, removable: true) }
                        .buttonStyle(PressScaleStyle())
                        .accessibilityLabel(Text("\(label) rengini çıkar"))
                } else {
                    tag(label, share.color, removable: false)
                }
            }
        }
    }

    private func tag(_ label: String, _ color: HexColor, removable: Bool) -> some View {
        HStack(spacing: 7) {
            ColorBead(color: Color(color))
            Text(verbatim: label)
            if removable { Image(systemName: "xmark").font(.system(size: 10, weight: .heavy)).foregroundStyle(Color.muted) }
        }
        .font(.rounded(15, .bold))
        .foregroundStyle(Color.ink)
        .padding(.leading, 10)
        .padding(.trailing, 13)
        .frame(minHeight: removable ? 40 : 34)
        .background(Color.field, in: Capsule())
    }
}

private struct MusicRow: View {
    let music: DayMusic
    let isPlaying: Bool
    let onToggle: (Ambience) -> Void

    var body: some View {
        switch music {
        case let .ambience(ambience):
            Button { onToggle(ambience) } label: { row(ambience.name, icon: isPlaying ? "pause.fill" : "play.fill") }.buttonStyle(PressScaleStyle())
        case let .link(text):
            if let url = URL(string: text), url.scheme?.hasPrefix("http") == true {
                Link(destination: url) { row(url.host() ?? text, icon: "arrow.up.right") }
            } else {
                row(text, icon: "music.note")
            }
        }
    }

    private func row(_ title: String, icon: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon).font(.system(size: 13, weight: .bold)).foregroundStyle(Color.night).frame(width: 32, height: 32).background(Color.gold, in: Circle())
            Text(verbatim: title).font(.rounded(16, .bold)).foregroundStyle(Color.ink).lineLimit(1)
            Spacer()
        }
        .padding(8)
        .background(Color.field, in: Capsule())
    }
}

private struct Tile: View {
    let title: LocalizedStringKey
    let icon: String
    var isOn = false
    var image: UIImage?
    let action: () -> Void

    var body: some View {
        Button(action: action) { TileLabel(title: title, icon: icon, isOn: isOn, image: image) }.buttonStyle(PressScaleStyle())
    }
}

private struct TileLabel: View {
    let title: LocalizedStringKey
    let icon: String
    var isOn = false
    var image: UIImage?

    var body: some View {
        VStack(spacing: 5) {
            Image(systemName: icon).font(.system(size: 19, weight: .semibold))
            Text(title).font(.rounded(13, .bold)).lineLimit(1).minimumScaleFactor(0.8)
        }
        .foregroundStyle(image != nil ? .white : isOn ? Color.night : .ink)
        .frame(maxWidth: .infinity, minHeight: 68)
        .background {
            if let image {
                Image(uiImage: image).resizable().scaledToFill().overlay(Color.black.opacity(0.45))
            } else {
                isOn ? Color.ink : Color.field
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 20))
    }
}
