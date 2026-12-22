internal import SwiftUI

struct CollectionExportOptionRow: View {
    @EnvironmentObject private var display: DisplaySettings
    @Environment(\.dynamicTypeSize) private var size
    @Environment(\.isEnabled) private var enabled
    @MovieDetailAccessibility private var accessibility
    @MovieDetailTheme private var theme
    let title: String
    let id: String
    let selected: Bool
    var independent = false
    let choose: () -> Void

    private var symbol: String {
        if independent { return selected ? "checkmark.square.fill" : "square" }
        return selected ? "checkmark.circle.fill" : "circle"
    }

    private var value: String {
        if independent { return selected ? "Ein" : "Aus" }
        return selected ? "Ausgewählt" : "Nicht ausgewählt"
    }

    var body: some View {
        let palette = theme.palette
        let pair = selected && enabled ? palette?.selection : nil
        let ink = enabled || accessibility.increasedContrast ? theme.text : theme.metadata
        let symbolInk = selected && !accessibility.increasedContrast ? display.tintColor : Color.primary
        let shape = RoundedRectangle(cornerRadius: display.pillCornerRadius, style: .continuous)
        Button(action: choose) {
            let layout = size.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
                : AnyLayout(HStackLayout(alignment: .center, spacing: display.metrics.rowHStackSpacing))
            layout {
                Image(systemName: symbol)
                    .foregroundStyle(pair?.foreground ?? (palette == nil ? symbolInk : ink))
                    .accessibilityHidden(true)
                Text(verbatim: title)
                    .font(.body.weight(selected ? .semibold : .regular))
                    .fixedSize(horizontal: false, vertical: true)
                    .multilineTextAlignment(.leading)
            }
            .foregroundStyle(pair?.foreground ?? ink)
            .padding(.horizontal, palette == nil ? 0 : display.metrics.chipHorizontalPadding)
            .padding(.vertical, display.metrics.compactRowVerticalPadding)
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .background(pair?.fill ?? .clear, in: shape)
            .overlay {
                if let palette, selected || accessibility.increasedContrast {
                    shape.strokeBorder(palette.controlOutline, lineWidth: accessibility.increasedContrast ? 2 : 1)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(verbatim: title))
        .accessibilityValue(Text(verbatim: value))
        .accessibilityAddTraits(selected && !independent ? .isSelected : [])
        .collectionExportRole(id)
    }
}
