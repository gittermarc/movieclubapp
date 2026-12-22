internal import SwiftUI

extension View {
    func movieNightChoiceButton(_ selected: Bool, standardTint: Color) -> some View {
        buttonStyle(MovieNightChoiceButton(selected: selected, standardTint: standardTint))
            .accessibilityAddTraits(selected ? .isSelected : [])
    }

    func movieNightSelection(_ selected: Bool) -> some View {
        modifier(MovieNightChoice(selected: selected))
    }

    /// Keep the native field, focus, keyboard and text selection. Its fill
    /// and cursor stay paired with the effective system scheme.
    func movieNightField() -> some View {
        textFieldStyle(.roundedBorder).modifier(MovieNightFieldOutline())
    }
}

private struct MovieNightChoiceButton: PrimitiveButtonStyle {
    let selected: Bool
    let standardTint: Color

    func makeBody(configuration: Configuration) -> some View {
        MovieNightChoiceBody(configuration: configuration, selected: selected, standardTint: standardTint)
    }
}

private struct MovieNightChoiceBody: View {
    let configuration: PrimitiveButtonStyleConfiguration
    let selected: Bool
    let standardTint: Color
    @MovieNightTheme private var theme

    var body: some View {
        if theme.palette == nil {
            Button(configuration).buttonStyle(.bordered).tint(standardTint)
        } else {
            Button(configuration).buttonStyle(MovieNightChoiceLabel(selected: selected))
        }
    }
}

private struct MovieNightChoiceLabel: ButtonStyle {
    let selected: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .padding(.horizontal, 8)
            .frame(minHeight: 44)
            .modifier(MovieNightChoice(selected: selected, pressed: configuration.isPressed))
            .contentShape(Rectangle())
    }
}

private struct MovieNightFieldOutline: ViewModifier {
    @MovieNightTheme private var theme

    func body(content: Content) -> some View {
        content
            .foregroundStyle(.primary)
            .overlay {
                if let palette = theme.palette {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .strokeBorder(palette.controlOutline, lineWidth: theme.highContrast ? 2 : 1)
                        .accessibilityHidden(true)
                        .allowsHitTesting(false)
                }
            }
    }
}

/// Callers keep the state symbol or text and the actual button/action.
private struct MovieNightChoice: ViewModifier {
    let selected: Bool
    var pressed = false
    @MovieNightTheme private var theme
    @Environment(\.isEnabled) private var enabled
    @Environment(\.movieClubAppearance) private var host

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: host?.settings.pillCornerRadius ?? 10, style: .continuous)
        let pair = theme.choice(selected: selected, enabled: enabled)
        content
            .foregroundStyle(theme.palette == nil ? AnyShapeStyle(.foreground) : AnyShapeStyle(pair.foreground))
            .background(theme.palette == nil ? Color.clear : pair.fill, in: shape)
            .overlay {
                if theme.palette != nil {
                    shape.strokeBorder(pressed && enabled ? pair.foreground : theme.outline, style: StrokeStyle(
                        lineWidth: pressed && enabled ? 3 : (selected || theme.highContrast ? 2 : 1),
                        dash: enabled ? [] : [4, 3]
                    ))
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
                }
            }
            .accessibilityAddTraits(selected ? .isSelected : [])
    }
}
