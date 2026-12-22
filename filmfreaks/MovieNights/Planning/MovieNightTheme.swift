internal import SwiftUI

/// A read-only view of the effective palette. No store, preference or clock.
@propertyWrapper
@MainActor
struct MovieNightTheme: DynamicProperty {
    private var reader = AppearancePaletteReader()
    @MovieDetailAccessibility private var accessibility

    init() {}

    var wrappedValue: MovieNightColors {
        MovieNightColors(palette: reader.current?.shellSurface, highContrast: accessibility.increasedContrast)
    }
}

struct MovieNightColors {
    let palette: AppearancePalette?
    let highContrast: Bool

    var text: Color { palette?.text ?? .primary }
    var metadata: Color { palette?.metadata ?? .secondary }
    var accent: Color { palette?.accent ?? .accentColor }
    var card: Color { palette?.card ?? Color(.secondarySystemGroupedBackground) }
    var inset: Color { palette?.inset ?? Color(.tertiarySystemGroupedBackground) }
    var soft: Color { palette?.softAccent ?? accent.opacity(0.12) }
    var outline: Color { palette?.controlOutline ?? (highContrast ? .primary : Color(.separator)) }
    var selection: AppearanceColorPair {
        palette?.selection ?? AppearanceColorPair(fill: soft, foreground: text)
    }

    func choice(selected: Bool, enabled: Bool) -> AppearanceColorPair {
        if !enabled { return AppearanceColorPair(fill: inset, foreground: metadata) }
        return selected ? selection : AppearanceColorPair(fill: card, foreground: text)
    }
}
