internal import SwiftUI

/// Keep the warning symbol distinct and the message readable on both surfaces.
struct MovieDetailWarningLabel: View {
    let message: String
    @MovieDetailTheme private var theme

    var body: some View {
        Label {
            Text(message).foregroundStyle(theme.palette?.text ?? .red)
        } icon: {
            Image(systemName: "exclamationmark.triangle").foregroundStyle(.red)
        }
        .fixedSize(horizontal: false, vertical: true)
    }
}

/// A label for links and menus. The existing gesture, role and identifier
/// belong to the enclosing control.
struct MovieDetailActionLabel: ViewModifier {
    var standard = Color.gray.opacity(0.12)
    var standardInk = AnyShapeStyle(.foreground)
    @MovieDetailTheme private var theme
    @Environment(\.isEnabled) private var enabled
    @Environment(\.movieClubAppearance) private var host

    func body(content: Content) -> some View {
        let pair = theme.palette?.actionColors(.secondary, enabled: enabled)
        let radius = theme.palette == nil ? 10 : host?.settings.pillCornerRadius ?? 10
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        content
            .foregroundStyle(pair.map { AnyShapeStyle($0.foreground) } ?? standardInk)
            .background(pair?.fill ?? standard, in: shape)
            .overlay {
                if let palette = theme.palette {
                    shape.strokeBorder(palette.controlOutline, style: StrokeStyle(
                        lineWidth: palette.accessibility.increasedContrast ? 2 : 1,
                        dash: enabled ? [] : [4, 3]))
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
            }
    }
}
