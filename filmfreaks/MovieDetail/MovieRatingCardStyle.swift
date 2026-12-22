internal import SwiftUI

/// A nil fill retains the material requested by the existing host.
enum MovieRatingCardStyle {
    static func opaqueSurface(
        accessibility: MovieDetailAccessibilitySettings,
        palette: AppearancePalette?,
        inset: Bool = false
    ) -> Color? {
        if let colors = palette?.shellSurface { return inset ? colors.inset : colors.card }
        return accessibility.reduceTransparency ? Color(.secondarySystemBackground) : nil
    }

    static func surface(
        _ material: Material,
        accessibility: MovieDetailAccessibilitySettings,
        palette: AppearancePalette? = nil,
        inset: Bool = false
    ) -> AnyShapeStyle {
        let fill = opaqueSurface(accessibility: accessibility, palette: palette, inset: inset)
        return fill.map { AnyShapeStyle($0) } ?? AnyShapeStyle(material)
    }

    static func border(
        tint: Color,
        accessibility: MovieDetailAccessibilitySettings,
        emphasized: Bool = false,
        palette: AppearancePalette? = nil
    ) -> Color {
        if let colors = palette?.shellSurface {
            if accessibility.increasedContrast { return colors.controlOutline }
            return emphasized ? colors.accent : colors.separator
        }
        if accessibility.increasedContrast { return Color.primary.opacity(0.65) }
        return tint.opacity(emphasized ? 0.34 : 0.18)
    }
}

struct MovieRatingCardFrame: ViewModifier {
    let tint: Color
    let radius: CGFloat
    var material: Material = .thinMaterial
    var emphasized = false
    var inset = false
    @MovieDetailTheme private var theme
    @MovieDetailAccessibility private var accessibility

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        let fill = MovieRatingCardStyle.surface(material, accessibility: accessibility,
                                                palette: theme.palette, inset: inset)
        let border = MovieRatingCardStyle.border(tint: tint, accessibility: accessibility,
                                                emphasized: emphasized, palette: theme.palette)
        content
            .background(fill, in: shape)
            .overlay {
                shape.stroke(border, lineWidth: accessibility.increasedContrast && theme.palette != nil ? 2 : 1)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
    }
}

nonisolated enum MovieRatingAccessibility {
    static func criterionLabel(name: String, value: String, count: Int? = nil) -> String {
        let result = "\(name), \(value)"
        guard let count else { return result }
        return "\(result), \(count) \(count == 1 ? "Beitrag" : "Beiträge")"
    }

    static func metricLabel(title: String, value: String, count: Int) -> String {
        let spokenTitle = title.replacingOccurrences(of: " Ø", with: "mittel")
        let spokenValue = value.replacingOccurrences(of: " / ", with: " von ")
        return "\(spokenTitle), \(spokenValue), \(count) \(count == 1 ? "Wertung" : "Wertungen")"
    }
}
