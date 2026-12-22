internal import SwiftUI
internal import UIKit

/// Retain dynamic colors for existing consumers of DisplaySettings.tintColor.
/// The same four sRGB tables serve the SwiftUI palette and UIKit trait changes.
enum AppearanceAccent {
    static let champagne = dynamic(light: AppearanceSwatches.champagne(dark: false).accent,
                                   dark: AppearanceSwatches.champagne(dark: true).accent)
    static let cobalt = dynamic(light: AppearanceSwatches.cobalt(dark: false).accent,
                               dark: AppearanceSwatches.cobalt(dark: true).accent)

    private static func dynamic(light: UInt32, dark: UInt32) -> Color {
        Color(uiColor: UIColor { traits in
            let rgb = traits.userInterfaceStyle == .dark ? dark : light
            return UIColor(red: CGFloat((rgb >> 16) & 255) / 255,
                           green: CGFloat((rgb >> 8) & 255) / 255,
                           blue: CGFloat(rgb & 255) / 255, alpha: 1)
        })
    }
}

extension DisplaySettings.AccentColorPreference {
    var designStyle: AppearanceSurfaceStyle? {
        switch self {
        case .champagne: return .redCarpet
        case .cobalt: return .driveIn
        default: return nil
        }
    }

    func designSwatches(in environment: EnvironmentValues) -> AppearanceSwatches? {
        guard let designStyle else { return nil }
        return AppearanceSwatches.colors(for: designStyle, dark: environment.colorScheme == .dark)
    }

    func swatch(in environment: EnvironmentValues) -> AppearanceColorPair {
        if let values = designSwatches(in: environment) {
            return AppearanceColorPair(fill: appearanceColor(values.accent),
                                       foreground: appearanceColor(values.onAccent))
        }
        let fill = color
        return AppearanceColorPair(fill: fill, foreground: AppearanceAccentContrast.checkmark(
            on: fill, in: environment
        ))
    }
}
