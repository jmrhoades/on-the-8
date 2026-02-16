import Foundation

public struct SongRecord: Codable, Equatable, Identifiable {
    public let id: UUID
    public var title: String
    public var key: String
    public var controlChange: Int
    public var bpm: String
    public var barCount: String
    public var accentColor: AccentColor
    public var createdAt: Date
    public var updatedAt: Date

    public init(id: UUID = UUID(),
                title: String,
                key: String,
                controlChange: Int,
                bpm: String,
                barCount: String,
                accentColor: AccentColor = .defaultAccent,
                createdAt: Date = Date(),
                updatedAt: Date = Date()) {
        self.id = id
        self.title = title
        self.key = key
        self.controlChange = controlChange
        self.bpm = bpm
        self.barCount = barCount
        self.accentColor = accentColor
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}

extension SongRecord {
    init(legacyDictionary: [String: Any]) {
        if let idString = legacyDictionary["id"] as? String, let uuid = UUID(uuidString: idString) {
            id = uuid
        } else {
            id = UUID()
        }
        title = legacyDictionary["title"] as? String ?? ""
        key = legacyDictionary["key"] as? String ?? ""
        if let cc = legacyDictionary["cc"] as? NSNumber {
            controlChange = cc.intValue
        } else if let ccString = legacyDictionary["cc"] as? String, let ccValue = Int(ccString) {
            controlChange = ccValue
        } else {
            controlChange = 1
        }
        if let bpmString = legacyDictionary["bpm"] as? String {
            bpm = bpmString
        } else if let bpmNumber = legacyDictionary["bpm"] as? NSNumber {
            bpm = bpmNumber.stringValue
        } else {
            bpm = ""
        }
        if let barString = legacyDictionary["barCount"] as? String {
            barCount = barString
        } else if let barNumber = legacyDictionary["barCount"] as? NSNumber {
            barCount = barNumber.stringValue
        } else if let legacyBarNumber = legacyDictionary["bar"] as? NSNumber {
            barCount = legacyBarNumber.stringValue
        } else if let legacyBarString = legacyDictionary["bar"] as? String {
            barCount = legacyBarString
        } else {
            barCount = "1"
        }
        if let colorString = legacyDictionary["accentColor"] as? String,
           let color = AccentColor(rawValue: colorString) {
            accentColor = color
        } else {
            accentColor = .defaultAccent
        }
        if let createdTimestamp = legacyDictionary["createdAt"] as? TimeInterval {
            createdAt = Date(timeIntervalSince1970: createdTimestamp)
        } else {
            createdAt = Date()
        }
        if let updatedTimestamp = legacyDictionary["updatedAt"] as? TimeInterval {
            updatedAt = Date(timeIntervalSince1970: updatedTimestamp)
        } else {
            updatedAt = Date()
        }
    }

    var legacyDictionary: [String: Any] {
        var dictionary: [String: Any] = [
            "title": title,
            "key": key,
            "cc": NSNumber(value: controlChange),
            "bpm": bpm,
            "barCount": barCount,
            "bar": barCount,
            "accentColor": accentColor.rawValue
        ]
        dictionary["id"] = id.uuidString
        dictionary["createdAt"] = createdAt.timeIntervalSince1970
        dictionary["updatedAt"] = updatedAt.timeIntervalSince1970
        return dictionary
    }
}
