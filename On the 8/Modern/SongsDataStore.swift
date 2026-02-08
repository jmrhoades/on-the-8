import Foundation

@objcMembers
public final class SongsDataStore: NSObject {
    public static let shared = SongsDataStore()

    private let defaults: UserDefaults
    private let legacyKey = "songsList"
    private let modernKey = "songLibrary.v1"
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    private override init() {
        defaults = .standard
        encoder.outputFormatting = [.sortedKeys]
        decoder.dateDecodingStrategy = .millisecondsSince1970
        encoder.dateEncodingStrategy = .millisecondsSince1970
        super.init()
    }

    public func bootstrapDefaults() {
        if defaults.array(forKey: legacyKey) == nil {
            defaults.set([], forKey: legacyKey)
        }
        if defaults.string(forKey: "barCountUnit") == nil {
            defaults.set("1", forKey: "barCountUnit")
        }
    }

    public func migrateLegacyLibraryIfNeeded() {
        guard defaults.data(forKey: modernKey) == nil else { return }
        let legacyArray = (defaults.array(forKey: legacyKey) as? [[String: Any]]) ?? []
        if legacyArray.isEmpty {
            save(records: [])
            return
        }
        let records = legacyArray.map { SongRecord(legacyDictionary: $0) }
        save(records: records)
    }

    private func loadRecords() -> [SongRecord] {
        guard let data = defaults.data(forKey: modernKey) else {
            return []
        }
        do {
            return try decoder.decode([SongRecord].self, from: data)
        } catch {
            return []
        }
    }

    private func save(records: [SongRecord]) {
        do {
            let data = try encoder.encode(records)
            defaults.set(data, forKey: modernKey)
            let legacyDictionaries = records.map { $0.legacyDictionary }
            defaults.set(legacyDictionaries, forKey: legacyKey)
        } catch {
            NSLog("Failed to encode song library: %@", error.localizedDescription)
        }
    }

    public func currentRecords() -> [SongRecord] {
        return loadRecords()
    }

    public func overwrite(with records: [SongRecord]) {
        save(records: records)
    }

    public func legacySongsList() -> NSMutableArray {
        let records = loadRecords()
        if records.isEmpty {
            let legacyArray = (defaults.array(forKey: legacyKey) as? [[String: Any]]) ?? []
            return NSMutableArray(array: legacyArray)
        }
        let dictionaries = records.map { $0.legacyDictionary }
        return NSMutableArray(array: dictionaries)
    }

    public func persistLegacyList(_ list: NSArray) {
        defaults.set(list, forKey: legacyKey)
        let dictionaries = list.compactMap { $0 as? [String: Any] }
        let records = dictionaries.map { SongRecord(legacyDictionary: $0) }
        save(records: records)
    }

    public func songDictionaryMatchingControlChange(_ controlChange: Int) -> NSDictionary? {
        let records = loadRecords()
        guard let record = records.first(where: { $0.controlChange == controlChange }) else {
            return nil
        }
        return record.legacyDictionary as NSDictionary
    }
}
