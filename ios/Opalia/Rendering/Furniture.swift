import CoreGraphics
import Metal
import simd

/// Ceviz ve pirinçten sabit parçalar.
enum FurniturePart: Int32 { case shelf, baseBack, baseFront, glassBack, glassFront }

/// Rafın ölçüleri şişe genişliğinden türer; şişeyle aynı bakış açısından çizilir.
struct ShelfMetrics: Hashable {
    static let faceHeight: CGFloat = 23
    private static let pitch = 0.20, depth = 1.5

    let unit: CGFloat
    /// Şişelerin durduğu üst yüzün ekrandaki yüksekliği.
    let topHeight: CGFloat

    init(bottleWidth: CGFloat) {
        unit = bottleWidth / 2 / CGFloat(BottleFrame.shelfHalf.x)
        topHeight = CGFloat(Self.depth * sin(Self.pitch)) * unit
    }

    var height: CGFloat { topHeight + Self.faceHeight }
    /// Şişe tabanının raf üst yüzüne girdiği pay.
    var overlap: CGFloat { topHeight * 0.62 + 2 }

    func halfSize(width: CGFloat) -> SIMD3<Float> {
        SIMD3(Float(width / 2 / unit), Float(Self.faceHeight / unit / CGFloat(cos(Self.pitch)) / 2), Float(Self.depth / 2))
    }
}

/// Fanus parçalarının birim küreye göre görüş alanları.
enum DomeFurniture {
    static let glassHalf = SIMD2<Float>(1.06, 1.06), glassCenter = SIMD2<Float>(0, 0)
    static let baseHalf = SIMD2<Float>(1, 0.45), baseCenter = SIMD2<Float>(0, -1)
    /// Plakanın merkezi, küre yarıçapı cinsinden aşağı doğru.
    static let plaqueY = 1.268
    /// Cam ve kaidenin toplam yüksekliği.
    static let totalHeight = 2.40

    static func frame(_ part: FurniturePart) -> (half: SIMD2<Float>, center: SIMD2<Float>) {
        part == .baseBack || part == .baseFront ? (baseHalf, baseCenter) : (glassHalf, glassCenter)
    }
}
