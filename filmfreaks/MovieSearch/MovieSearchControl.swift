internal import SwiftUI

extension View {
    /// Applied inside a button's label. Native menus, roles and tap targets
    /// remain the responsibility of the existing control.
    func searchControl(_ display: DisplaySettings, selected: Bool? = nil,
                       standard: Color = Color(.secondarySystemBackground),
                       ink: AnyShapeStyle = AnyShapeStyle(.foreground),
                       border: Color? = nil) -> some View {
        modifier(MovieSearchControl(display: display, selected: selected, standard: standard,
                                    ink: ink, border: border))
    }
}

private struct MovieSearchControl: ViewModifier {
    @ObservedObject var display: DisplaySettings
    let selected: Bool?
    let standard: Color
    let ink: AnyShapeStyle
    let border: Color?
    @Environment(\.isEnabled) private var enabled
    var reader = AppearancePaletteReader()

    func body(content: Content) -> some View {
        let palette = reader.customPalette(for: display)?.shellSurface
        let colors = MovieSearchColors(palette: palette)
        let option = selected.flatMap { colors.option(selected: $0) }
        let pair = (enabled ? option : nil) ?? palette?.actionColors(.secondary, enabled: enabled)
        let shape = RoundedRectangle(cornerRadius: display.pillCornerRadius, style: .continuous)
        let strong = palette?.accessibility.increasedContrast == true
        content
            .foregroundStyle(pair.map { AnyShapeStyle($0.foreground) } ?? ink)
            .background(pair?.fill ?? standard, in: shape)
            .overlay {
                if let line = palette?.controlOutline ?? border {
                    shape.strokeBorder(line, style: StrokeStyle(
                        lineWidth: strong || (palette != nil && selected == true) ? 2 : 1,
                        dash: enabled || palette == nil ? [] : [4, 3]
                    ))
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
                }
            }
    }
}
