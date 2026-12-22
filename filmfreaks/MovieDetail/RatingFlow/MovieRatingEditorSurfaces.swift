internal import SwiftUI

/// The editable control stays at the same structural position, including while
/// TextEditor owns the first responder. Only its background and stroke change.
struct MovieRatingFieldSurface: ViewModifier {
    enum Field { case comment, member, criteria }
    let field: Field
    var standardStroke: Color = .clear
    @Environment(\.movieClubAppearance) private var appearance
    @MovieDetailTheme private var theme
    @MovieDetailAccessibility private var accessibility

    func body(content: Content) -> some View {
        let palette = theme.palette
        let radius = palette == nil ? 12 : appearance?.settings.cardCornerRadius ?? 12
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        content
            .background {
                if let palette {
                    if field == .member {
                        shape.fill(palette.softAccent)
                    } else {
                        shape.fill(MovieRatingCardStyle.surface(.thinMaterial,
                            accessibility: accessibility, palette: palette, inset: field == .comment))
                    }
                } else if field == .comment {
                    shape.fill(Color(.secondarySystemGroupedBackground))
                }
            }
            .overlay {
                if let palette {
                    shape.strokeBorder(palette.controlOutline, lineWidth: accessibility.increasedContrast ? 2 : 1)
                        .accessibilityHidden(true)
                        .allowsHitTesting(false)
                } else if field == .comment {
                    shape.stroke(standardStroke, lineWidth: 1)
                        .allowsHitTesting(false)
                }
            }
    }
}

/// A fixed inset and an inline status can share the same opaque theme surface.
struct MovieRatingBarSurface: ViewModifier {
    let material: Material
    let edge: Alignment
    @MovieDetailTheme private var theme
    @MovieDetailAccessibility private var accessibility

    func body(content: Content) -> some View {
        content
            .background(MovieRatingCardStyle.surface(material, accessibility: accessibility, palette: theme.palette))
            .overlay(alignment: edge) {
                if let palette = theme.palette {
                    Rectangle()
                        .fill(accessibility.increasedContrast ? palette.controlOutline : palette.separator)
                        .frame(height: accessibility.increasedContrast ? 2 : 1)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
            }
    }
}
