internal import SwiftUI

/// Confine the control treatment to the two persistent menu triggers. Items,
/// disclosure indicators and selected options inside the menus remain native.
struct ContentLibraryMenuStyle: ViewModifier {
    let palette: AppearancePalette?
    let padding: CGFloat

    func body(content: Content) -> some View {
        if let palette {
            content.buttonStyle(LibraryMenuLabelStyle(palette: palette, padding: padding))
        } else {
            content.buttonStyle(.bordered)
        }
    }
}

private struct LibraryMenuLabelStyle: ButtonStyle {
    let palette: AppearancePalette
    let padding: CGFloat

    func makeBody(configuration: Configuration) -> some View {
        let outlined = palette.style == .driveIn
        let emphasized = configuration.isPressed || palette.accessibility.increasedContrast
        let shape = Capsule(style: .continuous)
        configuration.label
            .foregroundStyle(palette.accent)
            .padding(.horizontal, padding)
            .frame(minWidth: 44, minHeight: 44)
            .background(outlined && !configuration.isPressed ? palette.canvas : palette.softAccent, in: shape)
            .overlay {
                if outlined || emphasized {
                    shape.strokeBorder(palette.controlOutline,
                                       lineWidth: configuration.isPressed ? 3 : (emphasized ? 2 : 1))
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
            }
            .contentShape(shape)
    }
}
