import XCTest
@testable import OpaliaCore

final class ColorTests: XCTestCase {
    func testHexParsing() {
        XCTAssertEqual(HexColor(string: "#FFD03A"), HexColor(0xFFD03A))
        XCTAssertEqual(HexColor(string: "ffd03a"), HexColor(0xFFD03A))
        for bad in ["", "#", "#FFF", "#GGGGGG", "#FFD03A0", "kırmızı"] { XCTAssertNil(HexColor(string: bad), bad) }
        XCTAssertEqual(HexColor(0xFF00_1234), HexColor(0x001234), "Saydamlık baytı atılmalı")
    }

    func testComponentsAreClamped() {
        XCTAssertEqual(HexColor(red: 2, green: -1, blue: 0.5), HexColor(0xFF0080))
        XCTAssertEqual(HexColor(0xFF0000).rgb, SIMD3(1, 0, 0))
    }

    func testCodingUsesReadableText() throws {
        let data = try JSONEncoder().encode([HexColor(0x0A0B0C)])
        XCTAssertEqual(String(decoding: data, as: UTF8.self), ##"["#0A0B0C"]"##)
        XCTAssertThrowsError(try JSONDecoder().decode([HexColor].self, from: Data(#"["mavi"]"#.utf8)))
    }

    func testOKLCHRoundTripKeepsEveryEmotion() {
        for emotion in Emotion.allCases {
            XCTAssertLessThan(OKLCH(emotion.color).hex.distance(to: emotion.color), 0.01, "\(emotion)")
        }
    }

    func testOutOfGamutColorLosesChromaNotLightness() {
        let wild = OKLCH(lightness: 0.7, chroma: 0.6, hue: 150), shown = OKLCH(wild.hex)
        XCTAssertEqual(shown.lightness, 0.7, accuracy: 0.02)
        XCTAssertLessThan(shown.chroma, 0.4)
        XCTAssertEqual(shown.hue, 150, accuracy: 4)
    }

    func testHuePullTakesTheShortWay() {
        XCTAssertEqual(OKLCH(lightness: 0.7, chroma: 0.1, hue: 350).pulled(toward: 10, by: 0.5).hue, 0, accuracy: 1e-9)
        XCTAssertEqual(OKLCH(lightness: 0.7, chroma: 0.1, hue: 10).pulled(toward: 350, by: 0.5).hue.truncatingRemainder(dividingBy: 360), 0, accuracy: 1e-9)
    }

    func testDistanceIsSymmetric() {
        let a = Emotion.joy.color, b = Emotion.sad.color
        XCTAssertEqual(a.distance(to: a), 0)
        XCTAssertEqual(a.distance(to: b), b.distance(to: a), accuracy: 1e-12)
    }

    /// Hazır iksirler kürede birbirinden ayrılabilmeli; hiçbir palet bunu bozmamalı.
    func testEmotionsStayDistinctInEveryPalette() {
        for theme in PaletteTheme.allCases {
            let colors = Emotion.allCases.map { theme.apply(to: $0.color) }
            XCTAssertEqual(Set(colors).count, colors.count, "\(theme)")
        }
        let colors = Emotion.allCases.map(\.color)
        for (i, a) in colors.enumerated() { for b in colors.dropFirst(i + 1) { XCTAssertGreaterThan(a.distance(to: b), 0.07) } }
    }

    func testPalettesShiftTheMoodTheyPromise() {
        for emotion in Emotion.allCases {
            let base = OKLCH(emotion.color)
            XCTAssertEqual(PaletteTheme.cosmic.apply(to: emotion.color), emotion.color)
            XCTAssertLessThan(OKLCH(PaletteTheme.pastel.apply(to: emotion.color)).chroma, base.chroma)
            XCTAssertLessThan(OKLCH(PaletteTheme.deepNight.apply(to: emotion.color)).lightness, base.lightness)
        }
    }
}
