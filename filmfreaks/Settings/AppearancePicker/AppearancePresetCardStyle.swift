internal import SwiftUI
internal import UIKit

extension DisplaySettings.AppearancePreset {
    var appearanceTags: [String] {
        let config = configuration
        return [config.colorScheme.label, config.uiDensity.label, config.cardStyle.label]
    }

    var appearanceLabel: String {
        ([title, subtitle] + appearanceTags).joined(separator: ". ")
    }
}

/// A card samples its own configuration without applying it to the shared object.
struct AppearancePresetCardStyle {
    let background: Color
    let text: Color
    let details: Color
    let tag: Color
    let decoration: Color
    let line: Color
    let marker: AppearanceColorPair
    let outline: Color

    init(preset: DisplaySettings.AppearancePreset, settings: DisplaySettings,
         environment: EnvironmentValues, access: MovieDetailAccessibilitySettings) {
        let config = preset.configuration
        if config.surfaceStyle == .standard {
            let surface = Color(uiColor: .secondarySystemBackground)
            let raw = config.accentColor.color
            let ink = AppearanceAccentContrast.adjusted(
                raw, in: environment, dark: environment.colorScheme == .dark,
                increasedContrast: access.increasedContrast, against: [surface]
            )
            background = surface
            text = .primary
            details = AppearanceAccentContrast.adjusted(
                .gray, in: environment, dark: environment.colorScheme == .dark,
                increasedContrast: access.increasedContrast, against: [surface]
            )
            tag = raw.opacity(0.13)
            decoration = raw
            line = Color(uiColor: .separator)
            marker = AppearanceColorPair(fill: ink, foreground: AppearanceAccentContrast.checkmark(
                on: ink, in: environment
            ))
            outline = access.increasedContrast ? .primary : ink
        } else {
            let palette = settings.appearancePalette(for: config.surfaceStyle, in: environment,
                                                      accessibility: access, accent: .design)
            background = palette.card
            text = palette.text
            details = palette.metadata
            tag = palette.softAccent
            decoration = palette.ornament
            line = palette.decorativeLine
            marker = palette.primaryAction ?? palette.selection
            outline = palette.controlOutline
        }
    }
}
