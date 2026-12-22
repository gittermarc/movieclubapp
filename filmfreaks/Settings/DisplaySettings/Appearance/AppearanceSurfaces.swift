internal import SwiftUI

/// Keep the concrete native fallback chosen by each existing presentation.
extension AppearancePalette {
    func canvasColor(standard: Color) -> Color {
        style == .standard ? standard : canvas
    }

    func cardColor(standard: Color) -> Color {
        style == .standard ? standard : card
    }

    func textColor(standard: Color, isMetadata: Bool = false) -> Color {
        style == .standard ? standard : (isMetadata ? metadata : text)
    }

    /// The caller still supplies a checkmark or label and a selected accessibility trait.
    func selectionColors(standard: AppearanceColorPair) -> AppearanceColorPair {
        primaryAction == nil ? standard : selection
    }
}

extension View {
    /// For existing custom button labels, preserve their layout and native foreground.
    func appearanceSoftLabel(_ settings: DisplaySettings, standardFill: Color,
                             standardInk: AnyShapeStyle = AnyShapeStyle(.foreground)) -> some View {
        modifier(AppearanceSoftLabel(settings: settings, standardFill: standardFill,
                                     standardInk: standardInk))
    }
}

private struct AppearanceSoftLabel: ViewModifier {
    @ObservedObject var settings: DisplaySettings
    let standardFill: Color
    let standardInk: AnyShapeStyle
    @Environment(\.isEnabled) private var enabled
    var reader = AppearancePaletteReader()

    func body(content: Content) -> some View {
        let palette = reader.customPalette(for: settings)
        let pair = palette?.actionColors(.secondary, enabled: enabled)
        content
            .foregroundStyle(pair.map { AnyShapeStyle($0.foreground) } ?? standardInk)
            .background(pair?.fill ?? standardFill)
    }
}
