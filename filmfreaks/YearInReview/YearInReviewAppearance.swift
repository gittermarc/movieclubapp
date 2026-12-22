internal import SwiftUI

extension View {
    /// Applied to the two app pages only. The story is a sibling, and the
    /// artwork is drawn by the existing renderer outside this view tree.
    func yearInReviewAppSurface() -> some View {
        modifier(YearInReviewSurface())
            .modifier(MovieDetailAppearance())
    }
}

private struct YearInReviewSurface: ViewModifier {
    @MovieDetailTheme private var theme

    func body(content: Content) -> some View {
        content
            .background((theme.palette?.canvas ?? Color(.systemGroupedBackground)).ignoresSafeArea())
            .modifier(MovieDetailBar())
    }
}

struct YearInReviewDivider: View {
    @MovieDetailTheme private var theme

    var body: some View {
        Divider().overlay {
            if let palette = theme.palette {
                palette.separator.allowsHitTesting(false).accessibilityHidden(true)
            }
        }
    }
}

/// Keep the native control, its selected trait and any privacy hint intact.
struct YearInReviewChoice: ViewModifier {
    let selected: Bool
    @MovieDetailTheme private var theme
    @EnvironmentObject private var display: DisplaySettings
    @Environment(\.isEnabled) private var enabled

    func body(content: Content) -> some View {
        if let palette = theme.palette {
            content.buttonStyle(YearInReviewChoiceLabel(
                palette: palette, radius: display.pillCornerRadius, selected: selected, enabled: enabled
            ))
        } else {
            content.buttonStyle(.bordered)
        }
    }
}

private struct YearInReviewChoiceLabel: ButtonStyle {
    let palette: AppearancePalette
    let radius: CGFloat
    let selected: Bool
    let enabled: Bool

    func makeBody(configuration: Configuration) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        let fill = selected && enabled ? palette.selection.fill : palette.inset
        let ink = selected ? palette.selection.foreground : palette.text
        let pressed = configuration.isPressed && enabled
        let edge = selected || palette.accessibility.increasedContrast ? palette.controlOutline : palette.separator
        configuration.label
            .foregroundStyle(enabled ? ink : palette.metadata)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(fill, in: shape)
            .overlay {
                shape.strokeBorder(pressed ? ink : edge, style: StrokeStyle(
                    lineWidth: pressed ? 3 : (selected || palette.accessibility.increasedContrast ? 2 : 1),
                    dash: enabled ? [] : [4, 3]
                ))
                .allowsHitTesting(false)
                .accessibilityHidden(true)
            }
            .contentShape(shape)
    }
}
