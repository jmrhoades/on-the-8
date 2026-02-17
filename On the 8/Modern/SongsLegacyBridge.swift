import Foundation

/// Bridge type for converting between `SongRecord` and legacy dictionary format.
/// Kept for backward-compatible data round-trip testing.
public final class SongRecordBridge {
    public let identifier: String
    public var title: String
    public var key: String
    public var controlChange: Int
    public var bpm: String
    public var barCount: String
    public var accentColorName: String
    public let createdAt: Date
    public var updatedAt: Date

    public init(record: SongRecord) {
        identifier = record.id.uuidString
        title = record.title
        key = record.key
        controlChange = record.controlChange
        bpm = record.bpm
        barCount = record.barCount
        accentColorName = record.accentColor.rawValue
        createdAt = record.createdAt
        updatedAt = record.updatedAt
    }

    public func toSongRecord() -> SongRecord {
        let uuid = UUID(uuidString: identifier) ?? UUID()
        let accent = AccentColor(rawValue: accentColorName) ?? .defaultAccent
        return SongRecord(id: uuid,
                          title: title,
                          key: key,
                          controlChange: controlChange,
                          bpm: bpm,
                          barCount: barCount,
                          accentColor: accent,
                          createdAt: createdAt,
                          updatedAt: updatedAt)
    }

    public var legacyDictionary: NSDictionary {
        return toSongRecord().legacyDictionary as NSDictionary
    }
}
