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
@MainActor
struct AppearancePaletteReader: DynamicProperty {
    @Environment(\.self) private var environment
    @MovieDetailAccessibility private var accessibility

    init() {}

    /// Old controls and previews without any appearance context keep the native style.
    var current: AppearancePalette? {
        guard let host = environment.movieClubAppearance else { return nil }
        if host.scheme == environment.colorScheme && host.palette.accessibility == accessibility {
            return host.palette
        }
        return palette(for: host.settings)
    }

    func source(for settings: DisplaySettings) -> AppearanceAccentSource {
        guard let host = environment.movieClubAppearance, host.settings === settings else {
            return .currentSetting
        }
        return host.source
    }

    /// An independently hosted sheet can supply just its observed DisplaySettings.
    func palette(for settings: DisplaySettings) -> AppearancePalette {
        palette(for: settings.surfaceStyle, settings: settings, accent: source(for: settings))
    }

    /// A nil result preserves a control's original system styling and local tint.
    func customPalette(for settings: DisplaySettings) -> AppearancePalette? {
        guard settings.surfaceStyle != .standard || settings.accentColor.designStyle != nil else {
            return nil
        }
        if environment.movieClubAppearance?.settings === settings {
            return current
        }
        return palette(for: settings)
    }

    func palette(for style: AppearanceSurfaceStyle, settings: DisplaySettings,
                 accent: AppearanceAccentSource = .design) -> AppearancePalette {
        settings.appearancePalette(for: style, in: environment,
                                   accessibility: accessibility, accent: accent)
    }
}
