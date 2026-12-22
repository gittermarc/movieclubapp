internal import SwiftUI

/// The same cards appear in statistics and the year report. Resolve their
/// colors locally, including when a sheet has only the existing settings.
@propertyWrapper
@MainActor
struct StatsTheme: DynamicProperty {
    @EnvironmentObject private var display: DisplaySettings
    @Environment(\.self) private var environment
    private var reader = AppearancePaletteReader()

    init() {}

    var wrappedValue: StatsColors {
        StatsColors(palette: reader.customPalette(for: display)?.shellSurface,
                    plain: display.cardStyle == .plain, environment: environment)
    }
}

struct StatsColors {
    let palette: AppearancePalette?
    let plain: Bool
    let environment: EnvironmentValues

    var text: Color { palette?.text ?? .primary }
    var metadata: Color { palette?.metadata ?? .secondary }
    var card: Color {
        if let palette { return plain ? palette.canvas : palette.card }
        return plain ? Color(.systemBackground) : Color(.secondarySystemGroupedBackground)
    }
    var inset: Color {
        if let palette { return plain ? palette.card : palette.inset }
        return Color(.tertiarySystemBackground)
    }
    var chip: Color { palette?.inset ?? Color.gray.opacity(0.12) }
    var listRow: Color? { palette == nil ? nil : card }
    var separator: Color { palette?.separator ?? .clear }
    var increased: Bool { palette?.accessibility.increasedContrast == true }

    func range(selected: Bool) -> AppearanceColorPair {
        if let palette {
            return selected ? palette.selection : AppearanceColorPair(fill: inset, foreground: text)
        }
        let accent = Color.accentColor
        return AppearanceColorPair(fill: selected ? accent.opacity(0.18) : chip,
                                   foreground: selected ? accent : .primary)
    }

    /// Keep the source hue of the insight. Blend into the actual base in
    /// linear light so nested cards never add multiple transparent layers.
    func badge(_ hue: Color) -> Color {
        guard palette != nil else { return hue.opacity(0.15) }
        let surface = inset.resolve(in: environment)
        let signal = hue.resolve(in: environment)
        let fraction: Double = environment.colorScheme == .dark ? 0.06 : 0.14
        func mix(_ base: Float, _ component: Float) -> Double {
            Double(base) * (1 - fraction) + Double(component) * fraction
        }
        return Color(.sRGBLinear, red: mix(surface.linearRed, signal.linearRed),
                     green: mix(surface.linearGreen, signal.linearGreen),
                     blue: mix(surface.linearBlue, signal.linearBlue))
    }

    func deltaInk(_ hue: Color) -> Color {
        guard palette != nil else { return hue }
        return AppearanceAccentContrast.adjusted(hue, in: environment,
            dark: environment.colorScheme == .dark, increasedContrast: increased, against: [badge(hue)])
    }
}
