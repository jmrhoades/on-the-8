import XCTest
@testable import On_the_8

final class SongRecordBridgeTests: XCTestCase {
    func testBridgeRoundTrip() {
        let original = SongRecord(title: "Bridge Test",
                                  key: "C",
                                  controlChange: 12,
                                  bpm: "128",
                                  barCount: "8")
        let bridge = SongRecordBridge(record: original)

        XCTAssertEqual(bridge.identifier, original.id.uuidString)
        XCTAssertEqual(bridge.title, original.title)
        XCTAssertEqual(bridge.key, original.key)
        XCTAssertEqual(bridge.controlChange, original.controlChange)
        XCTAssertEqual(bridge.barCount, original.barCount)

        let reconstructed = bridge.toSongRecord()
        XCTAssertEqual(reconstructed.id, original.id)
        XCTAssertEqual(reconstructed.title, original.title)
        XCTAssertEqual(reconstructed.controlChange, original.controlChange)

        let legacyDictionary = bridge.legacyDictionary
        XCTAssertEqual(legacyDictionary["title"] as? String, original.title)
        XCTAssertEqual((legacyDictionary["cc"] as? NSNumber)?.intValue, original.controlChange)
    }
}
