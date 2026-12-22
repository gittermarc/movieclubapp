internal import SwiftUI

/// The active group keeps its opaque backing even when other groups
/// sit directly on the plain canvas. A poster is purely decorative.
struct GroupCardColors {
    let theme: MovieDetailColors
    let highlighted: Bool

    var surface: Color {
        guard let palette = theme.palette else { return Color(.secondarySystemBackground) }
        return highlighted || !theme.plain ? palette.card : palette.canvas
    }

    var outline: Color? {
        guard let palette = theme.palette else { return nil }
        if palette.accessibility.increasedContrast { return palette.controlOutline }
        if highlighted { return palette.accent }
        return theme.plain ? palette.separator : palette.decorativeLine
    }

    var trailingOpacity: Double { theme.palette == nil ? 0.24 : 0.9 }
}

/// New group and new member use the same inset. The original system
/// styles and the parents' bindings, keyboard and submit actions stay local.
struct GroupNameField: View {
    let title: String
    @Binding var text: String
    var inList = false
    @MovieDetailTheme private var theme
    @Environment(\.movieClubAppearance) private var appearance

    var body: some View {
        let prompt: Text? = theme.palette.map { Text(title).foregroundStyle($0.metadata) }
        let field = TextField(title, text: $text, prompt: prompt)
        if let palette = theme.palette {
            let shape = RoundedRectangle(cornerRadius: appearance?.settings.pillCornerRadius ?? 10, style: .continuous)
            field
                .textFieldStyle(.plain)
                .foregroundStyle(palette.text)
                .padding(.horizontal, 10)
                .frame(minHeight: 44)
                .background(palette.inset, in: shape)
                .overlay {
                    shape.strokeBorder(palette.controlOutline, lineWidth: palette.accessibility.increasedContrast ? 2 : 1)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
        } else if inList {
            field
        } else {
            field.textFieldStyle(.roundedBorder)
        }
    }
}
