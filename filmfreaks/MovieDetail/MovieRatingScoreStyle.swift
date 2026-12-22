internal import SwiftUI

/// A verdict owns its hue. The presentation only chooses its companion ink.
@propertyWrapper
@MainActor
struct MovieRatingScoreStyle: DynamicProperty {
    @Environment(\.self) private var environment
    @MovieDetailAccessibility private var accessibility
    private var reader = AppearancePaletteReader()

    init() {}

    var wrappedValue: MovieRatingScoreColors {
        MovieRatingScoreColors(palette: reader.current?.shellSurface, environment: environment,
                               accessibility: accessibility)
    }
}

struct MovieRatingScoreColors {
    let palette: AppearancePalette?
    let environment: EnvironmentValues
    let accessibility: MovieDetailAccessibilitySettings

    var text: Color { palette?.text ?? .primary }
    var neutral: Color {
        if accessibility.increasedContrast { return text }
        return palette?.metadata ?? ink(.gray)
    }

    /// Opaque score and value remain independent of material, image and theme.
    func badge(color: Color, selected: Bool) -> AppearanceColorPair {
        guard selected else {
            return AppearanceColorPair(fill: palette?.inset ?? Color(.tertiarySystemBackground),
                                       foreground: neutral)
        }
        let value = color.resolve(in: environment)
        let fill = value.opacity == 1 ? color : Color(.sRGBLinear, red: Double(value.linearRed),
            green: Double(value.linearGreen), blue: Double(value.linearBlue))
        return AppearanceColorPair(fill: fill, foreground: AppearanceAccentContrast.checkmark(
            on: fill, in: environment))
    }

    func criterionBadge(tint: Color, selected: Bool) -> AppearanceColorPair {
        if selected, let action = palette?.primaryAction { return action }
        return badge(color: tint, selected: selected)
    }

    /// The caller also distinguishes filled from hollow segments.
    func criterionMark(tint: Color, active: Bool) -> Color {
        guard active else { return neutral }
        return palette?.accent ?? ink(tint)
    }

    /// A track or icon sits directly on its surface. Adapt that small mark
    /// separately, leaving the verdict's numeric fill and spectrum intact.
    func ink(_ color: Color) -> Color {
        let surfaces: [Color]
        if let palette {
            surfaces = [palette.canvas, palette.card, palette.inset, palette.softAccent, palette.header]
        } else {
            surfaces = [Color(.systemBackground), Color(.secondarySystemBackground),
                        Color(.tertiarySystemBackground)]
        }
        return AppearanceAccentContrast.adjusted(color, in: environment,
            dark: environment.colorScheme == .dark, increasedContrast: accessibility.increasedContrast,
            against: surfaces)
    }
}
