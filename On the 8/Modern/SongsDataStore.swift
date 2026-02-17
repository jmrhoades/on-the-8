import Foundation

public final class SongsDataStore {
    public static let shared = SongsDataStore()

    private let defaults: UserDefaults
    private let modernKey = "songLibrary.v1"
    private let legacyKey = "songsList" // Read-only: for one-time migration
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    private init() {
        defaults = .standard
        encoder.outputFormatting = [.sortedKeys]
        decoder.dateDecodingStrategy = .millisecondsSince1970
        encoder.dateEncodingStrategy = .millisecondsSince1970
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

}
