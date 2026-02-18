import UIKit

/// Per-song accent color options. Each case generates three brightness tiers
/// that replace the legacy yellow1/yellow2/yellow3 pattern.
public enum AccentColor: String, Codable, CaseIterable {
    case yellow
    case mint
    case cyan
    case purple
    case pink

    /// Display name for the color picker menu.
    public var displayName: String {
        switch self {
        case .yellow: return "Yellow"
        case .mint:   return "Mint"
        case .cyan:   return "Cyan"
        case .purple: return "Purple"
        case .pink:   return "Pink"
        }
    }

    /// Full brightness — progress ring, active bar count, song title, BPM text
    public var tier1: UIColor {
        return baseColor
    }

    /// Medium brightness (~79%) — secondary highlights
    public var tier2: UIColor {
        return adjustedBrightness(0.79)
    }

    /// Low brightness (~40%) — muted/dim elements
    public var tier3: UIColor {
        return adjustedBrightness(0.40)
    }

    /// Companion system color for the progress ring gradient midpoint.
    public var gradientCompanion: UIColor {
        switch self {
        case .yellow: return .systemOrange
        case .mint:   return .systemGreen
        case .cyan:   return .systemBlue
        case .purple: return .systemIndigo
        case .pink:   return .systemRed
        }
    }

    public static let defaultAccent: AccentColor = .yellow

    /// Decode legacy raw values (gold → yellow, coral → pink, green → mint).
    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let raw = try container.decode(String.self)
        switch raw {
        case "gold":  self = .yellow
        case "coral": self = .pink
        case "green": self = .mint
        default:
            guard let value = AccentColor(rawValue: raw) else {
                self = .defaultAccent
                return
            }
            self = value
        }
    }

    // MARK: - Private

    private var baseColor: UIColor {
        switch self {
        case .yellow: return .systemYellow
        case .mint:   return .systemMint
        case .cyan:   return .systemCyan
        case .purple: return .systemPurple
        case .pink:   return .systemPink
        }
    }

    private func adjustedBrightness(_ target: CGFloat) -> UIColor {
        var h: CGFloat = 0, s: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        baseColor.getHue(&h, saturation: &s, brightness: &b, alpha: &a)
        return UIColor(hue: h, saturation: s, brightness: b * target, alpha: a)
    }
}
