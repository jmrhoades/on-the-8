import Foundation

public final class AppPreferences {
    public static let shared = AppPreferences()

    private let defaults: UserDefaults
    private let barCountKey = "barCountUnit"

    private init() {
        defaults = .standard
    }

    public var barCountSelectionIndex: Int {
        get {
            if let stringValue = defaults.string(forKey: barCountKey), let selection = Int(stringValue) {
                return selection
            }
            return defaults.integer(forKey: barCountKey)
        }
        set {
            let clampedValue = max(0, newValue)
            defaults.set("\(clampedValue)", forKey: barCountKey)
        }
    }
}
