internal import SwiftUI
internal import UIKit

extension View {
    func collectionExportRole(_ id: String) -> some View {
        accessibilityIdentifier(id)
            .collectionExportFootprint(id)
    }
}

/// One reading column, also in narrow windows. Opaque system colors work with
/// reduced transparency. Geometry comes from the user's existing display style.
struct CollectionExportPanel<Content: View>: View {
    @EnvironmentObject private var display: DisplaySettings
    @MovieDetailAccessibility private var accessibility
    let title: String
    @ViewBuilder let content: () -> Content

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: display.cardCornerRadius, style: .continuous)
        VStack(alignment: .leading, spacing: display.metrics.rowPadding) {
            Text(verbatim: title)
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
            content()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(display.metrics.cardPadding + 4)
        .background(Color(uiColor: .secondarySystemGroupedBackground), in: shape)
        .overlay {
            if accessibility.increasedContrast {
                shape.strokeBorder(Color.primary, lineWidth: 2)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
        }
    }
}

struct CollectionExportAction: View {
    @EnvironmentObject private var display: DisplaySettings
    let title: String
    let id: String
    var emphasized = false
    let perform: () -> Void

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: display.pillCornerRadius, style: .continuous)
        Button(action: perform) {
            Text(verbatim: title)
                .font(.body.weight(.semibold))
                .fixedSize(horizontal: false, vertical: true)
                .multilineTextAlignment(.center)
                .padding(display.metrics.rowPadding)
                .frame(maxWidth: .infinity, minHeight: 48)
                .foregroundStyle(emphasized ? Color(uiColor: .systemBackground) : Color.primary)
                .background(emphasized ? Color.primary : Color.clear, in: shape)
                .overlay { shape.strokeBorder(Color.primary, lineWidth: 1.5) }
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .collectionExportRole(id)
    }
}
