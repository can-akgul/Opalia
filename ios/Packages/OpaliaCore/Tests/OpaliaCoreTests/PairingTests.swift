import XCTest
@testable import OpaliaCore

/// Partnere giden veri ve ortak küre.
final class PairingTests: XCTestCase {
    /// Yeni bir alan eklenirse bu test durur: önce gizlilik kararı verilmelidir.
    func testPayloadCarriesOnlyTheseFields() throws {
        var record = Fixture.record()
        record.look.warp = Data([1])
        record.music = .ambience(.rain)
        let object = try JSONSerialization.jsonObject(with: JSONEncoder().encode(PartnerPayload(sharing: record))) as? [String: Any]
        XCTAssertEqual(Set(try XCTUnwrap(object).keys), ["day", "seed", "warp", "tints", "texture", "music"])
        let tint = (object?["tints"] as? [[String: Any]])?.first
        XCTAssertEqual(Set(try XCTUnwrap(tint).keys), ["color", "ratio"])
    }

    func testPartnerSeesTheSameOrb() {
        var record = Fixture.record(Fixture.today, [(.joy, 0.7), (.sad, 0.3)])
        record.look.texture = .gold
        let seen = PartnerPayload(sharing: record).look
        XCTAssertEqual(seen.seed, record.look.seed)
        XCTAssertEqual(seen.texture, .gold)
        XCTAssertEqual(seen.mix.map(\.ratio), [0.7, 0.3])
        XCTAssertTrue(seen.mix.allSatisfy { $0.name.isEmpty })
    }

    func testSharedOrbTakesHalfFromEach() throws {
        let mine = Fixture.record(Fixture.today, [(.joy, 1)]), theirs = PartnerPayload(sharing: Fixture.record(Fixture.today, [(.sad, 1)]))
        let shared = try XCTUnwrap(SharedOrb.look(mine: mine, partner: theirs))
        XCTAssertEqual(Set(shared.mix.map(\.color)), [Emotion.joy.color, Emotion.sad.color])
        XCTAssertEqual(shared.mix.map(\.ratio), [0.5, 0.5])
    }

    func testSharedOrbKeepsTheFourStrongestColors() throws {
        let mine = Fixture.record(Fixture.today, [(.joy, 0.5), (.peace, 0.3), (.love, 0.2)])
        let theirs = PartnerPayload(sharing: Fixture.record(Fixture.today, [(.sad, 0.6), (.focus, 0.3), (.anger, 0.1)]))
        let shared = try XCTUnwrap(SharedOrb.look(mine: mine, partner: theirs))
        XCTAssertEqual(shared.mix.count, 4)
        XCTAssertEqual(shared.mix.reduce(0) { $0 + $1.ratio }, 1, accuracy: 1e-9)
        XCTAssertFalse(shared.mix.map(\.color).contains(Emotion.anger.color))
    }

    func testEmptyOrbsMakeNoSharedOrb() {
        let empty = DayRecord(day: Fixture.today, look: OrbLook(seed: 1, mix: []))
        XCTAssertNil(SharedOrb.look(mine: empty, partner: PartnerPayload(sharing: empty)))
    }
}
