import Observation
import OpaliaCore
import SwiftUI

/// İksir rafı ve hazır paletler.
@MainActor @Observable
final class PotionShelfViewModel {
    @ObservationIgnored private let store: JournalStore
    @ObservationIgnored private let sound: SoundPlaying
    @ObservationIgnored private let haptics: HapticsPlaying
    @ObservationIgnored private let toaster: Toaster

    init(store: JournalStore, sound: SoundPlaying, haptics: HapticsPlaying, toaster: Toaster) {
        self.store = store
        self.sound = sound
        self.haptics = haptics
        self.toaster = toaster
    }

    var potions: [Potion] { store.shelf.potions }
    var theme: PaletteTheme { store.shelf.theme }

    func apply(_ theme: PaletteTheme) {
        withAnimation(.snappy) { store.update { $0.shelf.apply(theme) } }
        sound.play(.clink(volume: 0.07))
        haptics.tap(0.5)
    }

    func restoreDefaults() {
        withAnimation(.snappy) { store.update { $0.shelf.restoreDefaults() } }
        toaster.show(String(localized: "Varsayılan iksirler geri geldi"))
    }

    /// Paletin havasını gösteren örnek küre.
    func sample(_ theme: PaletteTheme) -> OrbLook {
        let mix = [Emotion.love, .focus, .joy, .peace].map { ColorShare(potionID: $0.rawValue, name: "", color: theme.apply(to: $0.color), ratio: 0.25) }
        return OrbLook(seed: 77, mix: mix)
    }
}
