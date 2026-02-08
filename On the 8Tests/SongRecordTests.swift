import XCTest
@testable import On_the_8

final class SongRecordTests: XCTestCase {
    func testLegacyDictionaryConversionAndRoundTrip() {
        let legacy: [String: Any] = [
            "title": "Test Song",
            "key": "Am",
            "cc": NSNumber(value: 7),
            "bpm": "120",
            "bar": "2",
            "createdAt": Date(timeIntervalSince1970: 100).timeIntervalSince1970,
            "updatedAt": Date(timeIntervalSince1970: 200).timeIntervalSince1970
        ]

        let record = SongRecord(legacyDictionary: legacy)
        XCTAssertEqual(record.title, "Test Song")
        XCTAssertEqual(record.key, "Am")
        XCTAssertEqual(record.controlChange, 7)
        XCTAssertEqual(record.bpm, "120")
        XCTAssertEqual(record.barCount, "2")
        XCTAssertEqual(record.createdAt.timeIntervalSince1970, 100, accuracy: 0.001)
        XCTAssertEqual(record.updatedAt.timeIntervalSince1970, 200, accuracy: 0.001)

        let roundTripped = record.legacyDictionary
        XCTAssertEqual(roundTripped["title"] as? String, "Test Song")
        XCTAssertEqual(roundTripped["key"] as? String, "Am")
        XCTAssertEqual((roundTripped["cc"] as? NSNumber)?.intValue, 7)
        XCTAssertEqual(roundTripped["bpm"] as? String, "120")
        XCTAssertEqual(roundTripped["barCount"] as? String, "2")
        XCTAssertNotNil(roundTripped["id"] as? String)
    }
}
