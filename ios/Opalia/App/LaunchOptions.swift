import Foundation
import OpaliaCore

/// Ekran görüntüsü ve testler için başlatma seçenekleri. Örnek veri bellekte kalır, kullanıcının arşivine dokunmaz.
struct LaunchOptions {
    enum Pairing: String { case unpaired, waiting, poured }

    /// `-demo`: örnek arşivle açılır.
    var usesDemoData = false
    /// `-demoToday`: örnek arşivde bugün de dolu olur.
    var fillsToday = false
    /// `-demoPairing unpaired|waiting|poured`
    var pairing: Pairing?
    /// `-empty`: ilk açılıştaki gibi boş, geçici arşiv.
    var startsEmpty = false
    /// `-welcome`: boş arşivde ilk açılış soruları ve anlatımıyla başlar.
    var showsOnboarding = false
    /// `-hostsTests`: birim testleri uygulamanın içinde koşar; hiçbir ekran ve servis kurulmaz.
    var hostsTests = false
    /// `-demoDate 2027-01-01`: örnek arşivi başka bir günde açar.
    var demoDay: DayKey?

    init(arguments: [String] = ProcessInfo.processInfo.arguments) {
        usesDemoData = arguments.contains("-demo")
        fillsToday = arguments.contains("-demoToday")
        showsOnboarding = arguments.contains("-welcome")
        startsEmpty = showsOnboarding || arguments.contains("-empty")
        hostsTests = arguments.contains("-hostsTests")
        if let index = arguments.firstIndex(of: "-demoPairing"), index + 1 < arguments.count { pairing = Pairing(rawValue: arguments[index + 1]) }
        if usesDemoData, let index = arguments.firstIndex(of: "-demoDate"), index + 1 < arguments.count { demoDay = DayKey(string: arguments[index + 1]) }
    }
}
