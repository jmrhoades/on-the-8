import UIKit

/// Design token system replacing PaintCode StyleKit.
///
/// Fixed colors: `DesignTokens.gray1`, `DesignTokens.cellBgColor`, etc.
/// Dynamic accent: `DesignTokens.accentTier1(forDict:)` or `AccentColor.gold.tier1`
@objcMembers
public final class DesignTokens: NSObject {

    // MARK: - Base Colors

    public static let white = UIColor(white: 1.0, alpha: 1.0)
    public static let black = UIColor(white: 0.0, alpha: 1.0)

    // MARK: - Gray Scale (white with varying alpha)

    public static let gray0 = UIColor(white: 1.0, alpha: 0.67)
    public static let gray1 = UIColor(white: 1.0, alpha: 0.50)
    public static let gray2 = UIColor(white: 1.0, alpha: 0.35)
    public static let gray3 = UIColor(white: 1.0, alpha: 0.12)

    // MARK: - Status Colors

    public static let red = UIColor(red: 0.986, green: 0.0, blue: 0.32, alpha: 1.0)
    public static let orange = UIColor(red: 0.988, green: 0.275, blue: 0.03, alpha: 1.0)
    public static let green = UIColor(red: 0.205, green: 0.785, blue: 0.237, alpha: 1.0)

    // MARK: - Structural Colors (dark theme)

    public static let navBarBgColor = UIColor(white: 0.16, alpha: 1.0)
    public static let navBarTitleColor = UIColor(white: 0.65, alpha: 1.0)
    public static let tableBgColor = UIColor(white: 0.05, alpha: 1.0)
    public static let cellBgAltColor = UIColor(white: 0.08, alpha: 1.0)
    public static let cellBgColor = UIColor(white: 0.157, alpha: 1.0)
    public static let cellSeparatorColor = UIColor(white: 1.0, alpha: 0.12)
    public static let cellSegmentColor = UIColor(white: 0.3, alpha: 1.0)
    public static let cellAssetColor = UIColor(white: 0.4, alpha: 1.0)
    public static let cellTextColor = UIColor(white: 0.5, alpha: 1.0)
    public static let cellTextFieldColor = UIColor(white: 0.961, alpha: 1.0)

    // MARK: - Legacy Accent Accessors (default gold, for code without song context)

    public static let yellow1 = AccentColor.gold.tier1
    public static let yellow2 = AccentColor.gold.tier2
    public static let yellow3 = AccentColor.gold.tier3

    // MARK: - Dynamic Accent (Obj-C interop)

    public class func accentTier1(forDict dict: NSDictionary) -> UIColor {
        return accentColor(from: dict).tier1
    }

    public class func accentTier2(forDict dict: NSDictionary) -> UIColor {
        return accentColor(from: dict).tier2
    }

    public class func accentTier3(forDict dict: NSDictionary) -> UIColor {
        return accentColor(from: dict).tier3
    }

    public class func accentColorNames() -> [String] {
        return AccentColor.allCases.map { $0.rawValue }
    }

    public class func color(forAccentName name: String) -> UIColor {
        guard let color = AccentColor(rawValue: name) else {
            return AccentColor.defaultAccent.tier1
        }
        return color.tier1
    }

    // MARK: - Private

    private class func accentColor(from dict: NSDictionary) -> AccentColor {
        guard let name = dict["accentColor"] as? String,
              let color = AccentColor(rawValue: name) else {
            return .defaultAccent
        }
        return color
    }
}
