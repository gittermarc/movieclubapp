internal import SwiftUI

struct CollectionExportOptionRow: View {
    @EnvironmentObject private var display: DisplaySettings
    @Environment(\.dynamicTypeSize) private var size
    @Environment(\.isEnabled) private var enabled
    @MovieDetailAccessibility private var accessibility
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
        Button(action: choose) {
            let layout = size.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
                : AnyLayout(HStackLayout(alignment: .center, spacing: display.metrics.rowHStackSpacing))
            layout {
                Image(systemName: symbol)
                    .foregroundStyle(selected && !accessibility.increasedContrast ? display.tintColor : Color.primary)
                    .accessibilityHidden(true)
                Text(verbatim: title)
                    .font(.body.weight(selected ? .semibold : .regular))
                    .fixedSize(horizontal: false, vertical: true)
                    .multilineTextAlignment(.leading)
            }
            .foregroundStyle(enabled || accessibility.increasedContrast ? Color.primary : Color.secondary)
            .padding(.vertical, display.metrics.compactRowVerticalPadding)
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(verbatim: title))
        .accessibilityValue(Text(verbatim: value))
        .accessibilityAddTraits(selected && !independent ? .isSelected : [])
        .collectionExportRole(id)
    }
}
