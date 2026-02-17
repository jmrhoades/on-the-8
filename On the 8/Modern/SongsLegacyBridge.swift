import Foundation

@objcMembers
public final class SongRecordBridge: NSObject {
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

    /// Creates a bridge from a legacy NSDictionary (callable from ObjC).
    public init(dictionary: NSDictionary) {
        let dict = dictionary as? [String: Any] ?? [:]
        let record = SongRecord(legacyDictionary: dict)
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

@objcMembers
public final class SongsLegacyBridge: NSObject {
    private static let sharedInstance = SongsLegacyBridge()
    private let store = SongsDataStore.shared

    @objc
    public class func shared() -> SongsLegacyBridge {
        return SongsLegacyBridge.sharedInstance
    }

    public func allRecords() -> [SongRecordBridge] {
        return store.currentRecords().map(SongRecordBridge.init(record:))
    }

    @discardableResult
    public func appendLegacyDictionary(_ dictionary: NSDictionary) -> SongRecordBridge {
        var records = store.currentRecords()
        let swiftDictionary = dictionary as? [String: Any] ?? [:]
        var record = SongRecord(legacyDictionary: swiftDictionary)
        record.updatedAt = Date()
        if let existingCreated = swiftDictionary["createdAt"] as? TimeInterval {
            record.createdAt = Date(timeIntervalSince1970: existingCreated)
        }
        records.append(record)
        store.overwrite(with: records)
        return SongRecordBridge(record: record)
    }
}
