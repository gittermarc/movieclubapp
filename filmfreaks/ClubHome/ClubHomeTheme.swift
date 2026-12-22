internal import SwiftUI

/// The shell supplies the current palette. A standalone host can also supply
/// only its display object and the effective scheme.
@propertyWrapper
struct ClubHomeTheme: DynamicProperty {
    @EnvironmentObject private var display: DisplaySettings
    @MovieDetailAccessibility private var access
    private var reader = AppearancePaletteReader()

    init() {}

    var wrappedValue: ClubHomeColors {
        let palette = display.surfaceStyle == .standard ? nil : reader.customPalette(for: display)
        return ClubHomeColors(palette: palette, display: display, access: access)
    }
}

/// A projection of the shared roles. Layout choices and the active surface
/// remain independent, including when a preset becomes "Individuell".
struct ClubHomeColors {
    let palette: AppearancePalette?
    let cards: Bool
    let access: MovieDetailAccessibilitySettings
    let accent: Color
    let soft: Color
    let date: Color
    let stroke: Color
    let subtle: Color

    init(palette: AppearancePalette?, display: DisplaySettings, access: MovieDetailAccessibilitySettings) {
        self.palette = palette
        self.access = access
        cards = display.cardStyle == .cards
        accent = palette?.accent ?? display.tintColor
        soft = palette?.softAccent ?? display.tintSoftBackground
        date = palette?.dateSurface ?? display.tintSoftBackground
        stroke = palette?.controlOutline ?? display.tintStroke
        subtle = palette?.inset ?? display.tintUltraSoftBackground
    }

    var text: AnyShapeStyle {
        guard let palette else { return AnyShapeStyle(.primary) }
        return AnyShapeStyle(palette.text)
    }

    var details: AnyShapeStyle {
        guard let palette else { return AnyShapeStyle(.secondary) }
        return AnyShapeStyle(palette.metadata)
    }

    var dateInk: Color {
        guard let palette else { return .primary }
        return palette.style == .redCarpet ? palette.accent : palette.text
    }

    var canvas: Color { palette?.canvas ?? Color(.systemGroupedBackground) }
    var card: Color { palette?.card ?? Color(.secondarySystemGroupedBackground) }
    var allowsGradient: Bool { !access.increasedContrast && !access.reduceTransparency }

    var stageHighlight: Color? {
        guard palette?.style == .redCarpet, allowsGradient else { return nil }
        return palette?.header
    }

    var heroHighlight: Color? {
        guard cards, allowsGradient, palette?.style != .driveIn else { return nil }
        return palette?.softAccent.opacity(0.5) ?? subtle
    }

    var status: AppearanceColorPair {
        palette?.selection ?? AppearanceColorPair(fill: soft, foreground: .primary)
    }

    func surface(emphasized: Bool) -> Color {
        if cards { return card }
        if emphasized, let palette { return palette.canvas }
        return .clear
    }

    func edge(emphasized: Bool) -> Color? {
        if access.increasedContrast { return palette?.controlOutline ?? .primary }
        guard let palette else { return emphasized ? stroke : nil }
        if emphasized && palette.style == .driveIn { return palette.controlOutline }
        return cards || emphasized ? palette.decorativeLine : nil
    }

    func edgeWidth(emphasized: Bool) -> CGFloat {
        if access.increasedContrast { return palette == nil ? 1.5 : 2.5 }
        return emphasized && palette?.style == .driveIn ? 2 : 1
    }
}
