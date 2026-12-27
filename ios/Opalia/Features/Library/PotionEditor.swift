import Observation
import OpaliaCore
import SwiftUI

/// Bir iksirin adını ve rengini düzenler ya da yenisini oluşturur.
@MainActor @Observable
final class PotionEditorViewModel {
    enum Tone: Double, CaseIterable {
        case dark = 0.62, medium = 0.74, light = 0.86

        var title: LocalizedStringKey {
            switch self {
            case .dark: "Koyu"
            case .medium: "Orta"
            case .light: "Açık"
            }
        }
    }

    nonisolated static let chromaRange = 0.03...0.26

    let potion: Potion?
    var name: String { didSet { if name.count > 14 { name = String(name.prefix(14)) } } }
    var row: ShelfRow
    private(set) var hue: Double
    /// Diskteki uzaklık, 0…1
    private(set) var saturation: Double
    private(set) var lightness: Double
    private var isTouched = false

    @ObservationIgnored private let store: JournalStore
    @ObservationIgnored private let toaster: Toaster

    init(potionID: String?, store: JournalStore, toaster: Toaster) {
        self.store = store
        self.toaster = toaster
        potion = potionID.flatMap { store.shelf[$0] }
        let color = OKLCH(potion?.color ?? HexColor(0x5FE0C0))
        name = potion?.name ?? ""
        row = potion?.row ?? .upper
        hue = color.hue
        lightness = color.lightness
        saturation = min(1, max(0, (color.chroma - Self.chromaRange.lowerBound) / (Self.chromaRange.upperBound - Self.chromaRange.lowerBound)))
    }

    var color: HexColor {
        if let potion, !isTouched { return potion.color }
        return Self.color(lightness: lightness, hue: hue, saturation: saturation).legible
    }

    nonisolated static func color(lightness: Double, hue: Double, saturation: Double) -> HexColor {
        OKLCH(lightness: lightness, chroma: chromaRange.lowerBound + saturation * (chromaRange.upperBound - chromaRange.lowerBound), hue: hue).hex
    }

    var shape: BottleShape { potion?.shape ?? store.shelf.nextShape }
    var tone: Tone { Tone.allCases.min { abs($0.rawValue - lightness) < abs($1.rawValue - lightness) }! }
    var canSave: Bool { !name.trimmingCharacters(in: .whitespaces).isEmpty }

    var warning: String? {
        store.shelf.lookalike(of: color, excluding: potion?.id).map { String(localized: "\($0.name) iksirine çok benziyor, kürede karışabilir.") }
    }
    var hint: String { potion?.emotion?.meaning ?? String(localized: "Diskte parmağını gezdir, rengini bul.") }

    func pick(hue: Double, saturation: Double) {
        self.hue = hue
        self.saturation = saturation
        isTouched = true
    }

    func pick(_ tone: Tone) {
        lightness = tone.rawValue
        isTouched = true
    }

    func save() {
        let name = name.trimmingCharacters(in: .whitespaces)
        if let potion {
            store.update {
                $0.shelf.edit(potion.id, name: name == potion.name ? nil : name, color: color)
                $0.shelf.move(potion.id, to: row)
            }
            toaster.show(String(localized: "Kaydedildi"))
        } else {
            var isHidden = false
            store.update { isHidden = $0.shelf.add(name: name, color: color, row: row).isHidden }
            toaster.show(isHidden ? String(localized: "\(name) eklendi. Döküm rafı dolu, yer açınca görünür.") : String(localized: "\(name) rafa eklendi"))
        }
    }

    /// Başarılıysa panel kapanabilir.
    func toggleVisibility() -> Bool {
        guard let potion else { return false }
        do {
            try store.update { try $0.shelf.setHidden(!potion.isHidden, for: potion.id) }
            toaster.show(potion.isHidden ? String(localized: "\(potion.name) döküm rafında") : String(localized: "\(potion.name) döküm rafından kalktı"))
            return true
        } catch PotionShelf.VisibilityError.full {
            toaster.show(String(localized: "Döküm rafı dolu (\(PotionShelf.capacity)). Önce birini kaldır."))
        } catch {
            toaster.show(String(localized: "Rafta en az iki iksir kalmalı"))
        }
        return false
    }
}

struct PotionEditor: View {
    @State var model: PotionEditorViewModel
    let onClose: () -> Void
    @FocusState private var isNaming: Bool

    var body: some View {
        Panel(close: close) {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Text(model.potion == nil ? "Yeni iksir" : "İksiri düzenle").font(.rounded(21, .heavy)).accessibilityAddTraits(.isHeader)
                    Spacer()
                    RoundButton(icon: "xmark", label: "Kapat", action: close).accessibilityIdentifier("close-panel")
                }
                TextField("Duygunun adı, ör. Tatlı Telaş", text: $model.name)
                    .focused($isNaming)
                    .submitLabel(.done)
                    .font(.rounded(16))
                    .padding(14)
                    .background(Color.field, in: RoundedRectangle(cornerRadius: 18))
                if !isNaming {
                    HStack(spacing: 16) {
                        BottleImage(color: model.color, shape: model.shape, width: 88)
                            .frame(width: 108, height: 176)
                            .background(Color(HexColor(0x121113)), in: RoundedRectangle(cornerRadius: 24))
                        ColorDisc(lightness: model.tone.rawValue, hue: model.hue, saturation: model.saturation, color: model.color, onPick: model.pick)
                            .frame(maxWidth: .infinity)
                    }
                    HStack(spacing: 8) {
                        ForEach(PotionEditorViewModel.Tone.allCases, id: \.self) { tone in
                            Chip(title: Text(tone.title), isOn: model.tone == tone) { model.pick(tone) }
                        }
                        Spacer(minLength: 0)
                        // Zorlayan duygular döküm rafının alt sırasında durur.
                        Chip(title: Text("Alt raf"), isOn: model.row == .lower) { model.row = model.row == .lower ? .upper : .lower }
                    }
                }
                Text(model.warning ?? model.hint).font(.rounded(14)).foregroundStyle(model.warning == nil ? Color.muted : .gold).frame(minHeight: 20)
                HStack(spacing: 10) {
                    if let potion = model.potion {
                        Button(potion.isHidden ? "Rafa koy" : "Kaldır") { if model.toggleVisibility() { close() } }.buttonStyle(QuietButtonStyle())
                    }
                    Button(model.potion == nil ? "Rafa ekle" : "Kaydet") { model.save(); close() }.buttonStyle(GoldButtonStyle()).disabled(!model.canSave)
                }
                .padding(.bottom, 12)
            }
            .foregroundStyle(Color.ink)
        }
    }

    private func close() {
        isNaming = false
        onClose()
    }
}

/// Ton ve doygunluğun tek dokunuşla seçildiği renk diski.
private struct ColorDisc: View {
    let lightness: Double
    let hue: Double
    let saturation: Double
    let color: HexColor
    let onPick: (Double, Double) -> Void
    private let size: CGFloat = 176

    var body: some View {
        let reach = Double(size) / 2 - 13, angle = hue * .pi / 180
        Image(uiImage: DiscImage.make(lightness: lightness))
            .resizable()
            .frame(width: size, height: size)
            .overlay {
                Circle().fill(Color(color)).overlay(Circle().strokeBorder(.white, lineWidth: 3)).frame(width: 32, height: 32)
                    .shadow(color: .black.opacity(0.5), radius: 4, y: 2)
                    .offset(x: CGFloat(cos(angle) * saturation * reach), y: CGFloat(sin(angle) * saturation * reach))
            }
            .contentShape(Circle())
            .gesture(DragGesture(minimumDistance: 0).onChanged { value in
                let x = Double(value.location.x - size / 2), y = Double(value.location.y - size / 2)
                onPick((atan2(y, x) * 180 / .pi + 360).truncatingRemainder(dividingBy: 360), min(1, hypot(x, y) / reach))
            })
            .accessibilityElement()
            .accessibilityLabel(Text("Renk diski"))
            .accessibilityAdjustableAction { direction in onPick((hue + (direction == .increment ? 10 : 350)).truncatingRemainder(dividingBy: 360), saturation) }
    }
}

@MainActor
private enum DiscImage {
    private static var cache: [Double: UIImage] = [:]

    static func make(lightness: Double) -> UIImage {
        if let image = cache[lightness] { return image }
        let side = 176.0, center = CGPoint(x: side / 2, y: side / 2)
        let image = UIGraphicsImageRenderer(size: CGSize(width: side, height: side)).image { context in
            context.cgContext.addEllipse(in: CGRect(x: 0, y: 0, width: side, height: side))
            context.cgContext.clip()
            for ring in stride(from: 22, to: 0, by: -1) {
                let radius = side / 2 * Double(ring) / 22
                for degree in stride(from: 0.0, to: 360, by: 4) {
                    let path = UIBezierPath()
                    path.move(to: center)
                    path.addArc(withCenter: center, radius: radius + 1, startAngle: (degree - 0.6) * .pi / 180, endAngle: (degree + 4.6) * .pi / 180, clockwise: true)
                    UIColor(Color(PotionEditorViewModel.color(lightness: lightness, hue: degree, saturation: Double(ring) / 22))).setFill()
                    path.fill()
                }
            }
        }
        cache[lightness] = image
        return image
    }
}
