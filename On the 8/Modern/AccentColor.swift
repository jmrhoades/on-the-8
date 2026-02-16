import UIKit

/// Per-song accent color options. Each case generates three brightness tiers
/// that replace the legacy yellow1/yellow2/yellow3 pattern.
public enum AccentColor: String, Codable, CaseIterable {
    case cyan
    case purple
    case coral
    case gold
    case green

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

    public static let defaultAccent: AccentColor = .gold

    // MARK: - Private

    private var baseColor: UIColor {
        switch self {
        case .cyan:
            return UIColor(red: 0.00, green: 0.83, blue: 1.00, alpha: 1.0)
        case .purple:
            return UIColor(red: 0.73, green: 0.33, blue: 1.00, alpha: 1.0)
        case .coral:
            return UIColor(red: 0.986, green: 0.0, blue: 0.32, alpha: 1.0)
        case .gold:
            return UIColor(red: 1.0, green: 0.804, blue: 0.0, alpha: 1.0)
        case .green:
            return UIColor(red: 0.205, green: 0.785, blue: 0.237, alpha: 1.0)
        }
    }

    private func adjustedBrightness(_ target: CGFloat) -> UIColor {
        var h: CGFloat = 0, s: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        baseColor.getHue(&h, saturation: &s, brightness: &b, alpha: &a)
        return UIColor(hue: h, saturation: s, brightness: b * target, alpha: a)
    }
}
