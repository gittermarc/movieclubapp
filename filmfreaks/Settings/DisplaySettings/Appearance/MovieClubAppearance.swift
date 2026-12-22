internal import SwiftUI

/// A snapshot for controls that also work in standalone system-only hosts.
/// Ownership stays with the existing live environment or the isolated fixture.
struct MovieClubAppearance {
    let settings: DisplaySettings
    let scheme: ColorScheme
    let source: AppearanceAccentSource
    let palette: AppearancePalette
}

private nonisolated struct MovieClubAppearanceKey: EnvironmentKey {
    static var defaultValue: MovieClubAppearance? { nil }
}

extension EnvironmentValues {
    var movieClubAppearance: MovieClubAppearance? {
        get { self[MovieClubAppearanceKey.self] }
        set { self[MovieClubAppearanceKey.self] = newValue }
    }
}

extension View {
    /// Apply at a presentation boundary. Only the preference goes upstream.
    func movieClubAppearance(_ settings: DisplaySettings,
                             accent: AppearanceAccentSource? = nil) -> some View {
        modifier(MovieClubAppearanceRoot(settings: settings, accent: accent))
    }
}

private struct MovieClubAppearanceRoot: ViewModifier {
    @ObservedObject var settings: DisplaySettings
    let accent: AppearanceAccentSource?
    @Environment(\.colorScheme) private var scheme
    var reader = AppearancePaletteReader()

    func body(content: Content) -> some View {
        let source = accent ?? reader.source(for: settings)
        let palette = reader.palette(for: settings.surfaceStyle, settings: settings, accent: source)
        let appearance = MovieClubAppearance(
            settings: settings, scheme: scheme, source: source, palette: palette
        )
        content
            .environmentObject(settings)
            .environment(\.movieClubAppearance, appearance)
            .fontDesign(settings.preferredFontDesign)
            .tint(palette.accent)
            .preferredColorScheme(settings.preferredColorScheme)
    }
}
