internal import SwiftUI

extension View {
    func appearancePrimaryAction(_ settings: DisplaySettings? = nil) -> some View {
        buttonStyle(AppearanceActionStyle(kind: .primary, settings: settings))
    }

    func appearanceSecondaryAction(_ settings: DisplaySettings? = nil) -> some View {
        buttonStyle(AppearanceActionStyle(kind: .secondary, settings: settings))
    }
}

/// Keep the original primitive button, role, activation and accessibility behavior.
/// The style is applied only at individual actions, never to a container or menu.
private struct AppearanceActionStyle: PrimitiveButtonStyle {
    let kind: AppearanceActionKind
    let settings: DisplaySettings?

    func makeBody(configuration: Configuration) -> some View {
        AppearanceActionBody(configuration: configuration, kind: kind, settings: settings)
    }
}

private struct AppearanceActionBody: View {
    let configuration: PrimitiveButtonStyleConfiguration
    let kind: AppearanceActionKind
    let settings: DisplaySettings?
    @Environment(\.movieClubAppearance) private var host

    var body: some View {
        if let display = settings ?? host?.settings {
            ObservedAppearanceAction(configuration: configuration, kind: kind, display: display)
        } else {
            NativeAppearanceAction(configuration: configuration, kind: kind)
        }
    }
}

private struct ObservedAppearanceAction: View {
    let configuration: PrimitiveButtonStyleConfiguration
    let kind: AppearanceActionKind
    @ObservedObject var display: DisplaySettings
    @Environment(\.isEnabled) private var enabled
    var reader = AppearancePaletteReader()

    var body: some View {
        if let palette = reader.customPalette(for: display),
           let colors = palette.actionColors(kind, enabled: enabled, role: configuration.role) {
            Button(configuration)
                .buttonStyle(AppearanceFilledStyle(
                    colors: colors, outline: palette.controlOutline,
                    highContrast: palette.accessibility.increasedContrast,
                    enabled: enabled, radius: display.pillCornerRadius,
                    padding: display.metrics.chipHorizontalPadding
                ))
        } else {
            NativeAppearanceAction(configuration: configuration, kind: kind)
        }
    }
}

private struct NativeAppearanceAction: View {
    let configuration: PrimitiveButtonStyleConfiguration
    let kind: AppearanceActionKind

    var body: some View {
        if kind == .primary {
            Button(configuration).buttonStyle(.borderedProminent)
        } else {
            Button(configuration).buttonStyle(.bordered)
        }
    }
}

private struct AppearanceFilledStyle: ButtonStyle {
    let colors: AppearanceColorPair
    let outline: Color
    let highContrast: Bool
    let enabled: Bool
    let radius: CGFloat
    let padding: CGFloat

    func makeBody(configuration: Configuration) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        let pressed = configuration.isPressed && enabled
        configuration.label
            .foregroundStyle(colors.foreground)
            .tint(colors.foreground)
            .environment(\.appearanceActionInk, colors.foreground)
            .padding(.horizontal, padding)
            .padding(.vertical, 4)
            .frame(minHeight: 44)
            .background(colors.fill, in: shape)
            .overlay {
                shape.strokeBorder(
                    pressed ? colors.foreground : outline,
                    style: StrokeStyle(lineWidth: pressed ? 3 : (highContrast ? 2 : 1),
                                       dash: enabled ? [] : [4, 3])
                )
                .allowsHitTesting(false)
                .accessibilityHidden(true)
            }
            .contentShape(shape)
    }
}
