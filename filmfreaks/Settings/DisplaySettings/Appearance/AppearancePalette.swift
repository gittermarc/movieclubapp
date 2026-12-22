internal import SwiftUI

/// A fill and its label always travel together.
struct AppearanceColorPair {
    let fill: Color
    let foreground: Color
}

struct AppearancePalette {
    let style: AppearanceSurfaceStyle
    let accessibility: MovieDetailAccessibilitySettings
    let canvas: Color
    let card: Color
    let inset: Color
    let header: Color
    let dateSurface: Color
    let text: Color
    let metadata: Color
    let accent: Color
    let softAccent: Color
    /// nil keeps the existing native prominent button and its system foreground.
    let primaryAction: AppearanceColorPair?
    let selection: AppearanceColorPair
    let controlOutline: Color
    let separator: Color
    /// Never use these two roles for state, control bounds or text.
    let decorativeLine: Color
    let ornament: Color

    var allowsMotion: Bool { !accessibility.reduceMotion }

    var usesSystemMaterial: Bool {
        style == .standard && !accessibility.reduceTransparency
    }

    /// The caller retains its original choice of material and opaque system fallback.
    func cardSurface(_ material: Material, standardFallback: Color) -> AnyShapeStyle {
        if usesSystemMaterial { return AnyShapeStyle(material) }
        return AnyShapeStyle(style == .standard ? standardFallback : card)
    }
}

enum AppearanceAccentSource {
    case design
    case currentSetting
}

/// Read effective values inside the presenting hierarchy, including test overrides.
/// The surface choice is an explicit input until the settings are wired in PR 02.
@MainActor
struct AppearancePaletteReader: DynamicProperty {
    @Environment(\.self) private var environment
    @MovieDetailAccessibility private var accessibility

    init() {}

    func palette(for style: AppearanceSurfaceStyle, settings: DisplaySettings,
                 accent: AppearanceAccentSource = .design) -> AppearancePalette {
        settings.appearancePalette(for: style, in: environment,
                                   accessibility: accessibility, accent: accent)
    }
}
