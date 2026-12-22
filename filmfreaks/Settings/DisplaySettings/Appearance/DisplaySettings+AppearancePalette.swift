internal import SwiftUI
internal import UIKit

extension DisplaySettings {
    /// Pure presentation read. Never applies a preset or edits the selected accent.
    func appearancePalette(
        for style: AppearanceSurfaceStyle,
        in environment: EnvironmentValues,
        accessibility: MovieDetailAccessibilitySettings,
        accent: AppearanceAccentSource = .design
    ) -> AppearancePalette {
        let dark = environment.colorScheme == .dark
        guard let swatches = AppearanceSwatches.colors(for: style, dark: dark) else {
            return standardPalette(accessibility)
        }

        let canvas = appearanceColor(swatches.canvas)
        let card = appearanceColor(swatches.card)
        let inset = appearanceColor(swatches.inset)
        let header = appearanceColor(swatches.header)
        let date = appearanceColor(swatches.date)
        let soft = appearanceColor(swatches.softAccent)
        let text = appearanceColor(swatches.text)
        let metadata = appearanceColor(swatches.metadata)
        let high = accessibility.increasedContrast
        let onAccent = appearanceColor(swatches.onAccent)
        let ink: Color
        switch accent {
        case .design:
            ink = appearanceColor(swatches.accent)
        case .currentSetting:
            ink = AppearanceAccentContrast.adjusted(
                tintColor, in: environment, dark: dark, increasedContrast: high,
                against: [canvas, card, inset, header, date, soft, onAccent]
            )
        }
        let action = AppearanceColorPair(fill: ink, foreground: onAccent)
        let selection = style == .redCarpet
            ? AppearanceColorPair(fill: soft, foreground: ink) : action
        return AppearancePalette(
            style: style, accessibility: accessibility,
            canvas: canvas, card: card, inset: inset, header: header, dateSurface: date,
            text: text, metadata: metadata, accent: ink, softAccent: soft,
            primaryAction: action, selection: selection, controlOutline: high ? text : ink,
            separator: high || accessibility.reduceTransparency ? metadata : metadata.opacity(0.82),
            decorativeLine: appearanceColor(swatches.decorativeLine),
            ornament: appearanceColor(swatches.ornament)
        )
    }

    private func standardPalette(_ accessibility: MovieDetailAccessibilitySettings) -> AppearancePalette {
        AppearancePalette(
            style: .standard, accessibility: accessibility,
            canvas: Color(.systemGroupedBackground), card: Color(.secondarySystemGroupedBackground),
            inset: Color(.tertiarySystemGroupedBackground), header: Color(.systemBackground),
            dateSurface: tintSoftBackground, text: .primary, metadata: .secondary,
            accent: tintColor, softAccent: tintSoftBackground, primaryAction: nil,
            selection: AppearanceColorPair(fill: tintSoftBackground, foreground: .primary),
            controlOutline: accessibility.increasedContrast ? .primary : tintStroke,
            separator: Color(.separator), decorativeLine: tintStroke, ornament: .clear
        )
    }
}

private func appearanceColor(_ rgb: UInt32) -> Color {
    Color(.sRGB, red: Double((rgb >> 16) & 255) / 255,
          green: Double((rgb >> 8) & 255) / 255, blue: Double(rgb & 255) / 255)
}
