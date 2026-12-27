import Foundation

/// Fanusa bakan göz: bütüne bakar, serbestçe yakınlaşır ya da tek bir küreye kilitlenir.
/// Uzunluklar fanusun yarıçapı cinsindendir, bu yüzden ekran boyundan bağımsızdır; y ekrandaki gibi aşağı doğrudur.
public struct DomeCamera: Equatable, Sendable {
    /// Gözün fanus merkezine uzaklığı.
    public static let distance = 3.6
    public static let zoomRange = 0.75...6.0
    /// Kilitlenince kürenin ekrandaki yarıçapı ve durduğu yer.
    static let closeUp = 0.30, focusPoint = SIMD2(0, 0.10)

    public private(set) var zoom = 1.0
    /// Fanus merkezinin kayması.
    public private(set) var offset = SIMD2<Double>()
    public private(set) var isLocked = false

    private var targetZoom = 1.0
    private var targetOffset = SIMD2<Double>()

    public init() {}

    /// Kürelerin arasına girilmiş mi?
    public var isClose: Bool { targetZoom > 1.05 }

    // MARK: İzdüşüm

    public static func scale(at depth: Float) -> Double { distance / (distance - Double(depth)) }

    public func place(_ p: SIMD3<Float>) -> (point: SIMD2<Double>, scale: Double) {
        let s = Self.scale(at: p.z) * zoom
        return (offset + SIMD2(Double(p.x), -Double(p.y)) * s, s)
    }

    /// Kilitli kürenin önünü kapatan küreler saydamlaşır.
    public func opacity(of p: SIMD3<Float>, inFrontOf focus: SIMD3<Float>, radius: Float) -> Float {
        guard isLocked, p.z > focus.z, radius > 0 else { return 1 }
        let a = SIMD2(p.x, p.y) * Float(Self.scale(at: p.z)), b = SIMD2(focus.x, focus.y) * Float(Self.scale(at: focus.z))
        let gap = ((a - b) * (a - b)).sum().squareRoot() / radius
        let near = 1 - Self.smooth((gap - 2) / 2.5), ahead = Self.smooth((p.z - focus.z) / radius)
        return 1 - 0.92 * near * ahead
    }

    private static func smooth(_ x: Float) -> Float {
        let t = min(1, max(0, x))
        return t * t * (3 - 2 * t)
    }

    // MARK: Hareket

    /// Küreye uçar ve onu izler.
    public mutating func lock(orbRadius: Double) {
        isLocked = true
        targetZoom = min(Self.zoomRange.upperBound, max(1.35, Self.closeUp / max(0.001, orbRadius)))
    }

    /// Kilidi bırakır, olduğu yerde kalır.
    public mutating func unlock() {
        guard isLocked else { return }
        isLocked = false
        targetZoom = zoom
        targetOffset = clamped(offset, at: zoom)
    }

    /// Bütün fanusa döner.
    public mutating func reset() {
        isLocked = false
        targetZoom = 1
        targetOffset = SIMD2()
    }

    /// `anchor` ekranda yerinde kalır. Parmakla yakınlaştırma beklemez, düğmeler yumuşak gider.
    public mutating func zoom(by factor: Double, around anchor: SIMD2<Double>, isImmediate: Bool) {
        let next = min(Self.zoomRange.upperBound, max(Self.zoomRange.lowerBound, targetZoom * factor))
        if next < 1.05 { isLocked = false }
        targetOffset = clamped(anchor - (anchor - targetOffset) * (next / targetZoom), at: next)
        targetZoom = next
        guard isImmediate, !isLocked else { return }
        zoom = next
        offset = targetOffset
    }

    private func clamped(_ offset: SIMD2<Double>, at zoom: Double) -> SIMD2<Double> {
        let limit = SIMD2(repeating: max(0, zoom - 1) * 1.2)
        return offset.clamped(lowerBound: -limit, upperBound: limit)
    }

    /// `focus` kilitli kürenin o anki yeridir. `isInstant` hareketi azalt ayarı içindir.
    public mutating func advance(by dt: Double, focus: SIMD3<Float>?, isInstant: Bool = false) {
        let ease = isInstant ? 1 : 1 - exp(-dt * 4.5)
        zoom *= pow(targetZoom / zoom, ease)
        if abs(targetZoom - zoom) < 0.0005 { zoom = targetZoom }
        if isLocked, let focus {
            targetOffset = Self.focusPoint - SIMD2(Double(focus.x), -Double(focus.y)) * (Self.scale(at: focus.z) * zoom)
        }
        offset += (targetOffset - offset) * ease
        let rest = targetOffset - offset
        if (rest * rest).sum() < 1e-7 { offset = targetOffset }
    }

    /// Kilitli küreyi öne getirmek için fanusun bu karede dönmesi gereken açı.
    public func turn(toFace p: SIMD3<Float>, dt: Double, isInstant: Bool = false) -> Float {
        guard isLocked, (p.x * p.x + p.z * p.z).squareRoot() > 0.05 else { return 0 }
        return -atan2(p.x, p.z) * (isInstant ? 1 : Float(1 - exp(-dt * 4)))
    }
}
