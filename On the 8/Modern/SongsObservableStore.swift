import Foundation

/// Thin Observable wrapper around SongsDataStore.
/// Replaces the NSMutableArray-based song management in SongsViewController.
@MainActor
@Observable
final class SongsObservableStore {
    var songs: [SongRecord] = []

    @ObservationIgnored private let store = SongsDataStore.shared

    init() {
        reload()
    }

    func reload() {
        songs = store.currentRecords()
    }

    func addSong(afterIndex index: Int? = nil) {
        let cc = nextAvailableCC()
        let newSong = SongRecord(
            title: "",
            key: "",
            controlChange: cc,
            bpm: "",
            barCount: "1"
        )
        if let index, index < songs.count {
            songs.insert(newSong, at: index + 1)
        } else {
            songs.append(newSong)
        }
        persist()
    }

    func deleteSong(at index: Int) {
        guard songs.indices.contains(index) else { return }
        songs.remove(at: index)
        persist()
    }

    func deleteSong(id: UUID) {
        songs.removeAll { $0.id == id }
        persist()
    }

    func updateSong(_ record: SongRecord) {
        if let index = songs.firstIndex(where: { $0.id == record.id }) {
            songs[index] = record
        } else {
            songs.append(record)
        }
        persist()
    }

    func updateSongField(id: UUID, title: String? = nil, key: String? = nil) {
        guard let index = songs.firstIndex(where: { $0.id == id }) else { return }
        if let title { songs[index].title = title }
        if let key { songs[index].key = key }
        songs[index].updatedAt = Date()
        persist()
    }

    func updateSongAccentColor(id: UUID, color: AccentColor) {
        guard let index = songs.firstIndex(where: { $0.id == id }) else { return }
        songs[index].accentColor = color
        songs[index].updatedAt = Date()
        persist()
    }

    func updateSongControlChange(id: UUID, cc: Int) {
        guard let index = songs.firstIndex(where: { $0.id == id }) else { return }
        songs[index].controlChange = cc
        songs[index].updatedAt = Date()
        persist()
    }

    func updateSongBarCount(id: UUID, pickerIndex: Int) {
        guard let index = songs.firstIndex(where: { $0.id == id }) else { return }
        songs[index].barCount = "\(pickerIndex)"
        songs[index].updatedAt = Date()
        persist()
    }

    func indexForControlChange(_ value: Int) -> Int? {
        songs.firstIndex { $0.controlChange == value }
    }

    /// Bar count options matching the legacy picker titles.
    static let barCountOptions = [4, 8, 16, 24, 32, 40, 48, 56, 64]

    /// Resolve a bar count picker index to actual bar count value.
    static func barCountValue(forIndex index: Int) -> Int {
        guard barCountOptions.indices.contains(index) else { return 8 }
        return barCountOptions[index]
    }

    /// Resolve a song's barCount string to the actual bar count value.
    func barCountUnit(for song: SongRecord) -> Int {
        let index = Int(song.barCount) ?? 1
        return Self.barCountValue(forIndex: index)
    }

    private func persist() {
        store.overwrite(with: songs)
    }

    private func nextAvailableCC() -> Int {
        let used = Set(songs.map(\.controlChange))
        for cc in 1...128 {
            if !used.contains(cc) { return cc }
        }
        return 1
    }
}
