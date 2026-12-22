internal import SwiftUI

/// Inside the existing scroll region, so the controls and film actions
/// stay reachable even with large text in a narrow split.
struct ContentBacklogHeading: View {
    let hasEvidence: Bool
    @EnvironmentObject private var display: DisplaySettings
    @MovieDetailAccessibility private var accessibility
    @ContentLibraryTheme private var theme

    var body: some View {
        VStack(alignment: .leading, spacing: display.metrics.cardVerticalSpacing) {
            Label("Aus eurem Backlog", systemImage: "person.2.fill")
                .font(.headline)
                .foregroundStyle(theme.palette?.accent ?? (accessibility.increasedContrast ? Color.primary : display.tintColor))
            Text(hasEvidence
                ? "Nach Clubgeschmack sortiert. Grundlage sind eure bisherigen Bewertungen."
                : "Für diese Filme fehlen eindeutige Hinweise aus euren Bewertungen. Die bisherige Reihenfolge bleibt.")
                .font(.subheadline)
                .foregroundStyle(theme.text)
        }
        .fontDesign(display.preferredFontDesign)
        .fixedSize(horizontal: false, vertical: true)
        .padding(.vertical, display.metrics.rowPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
        .accessibilityIdentifier("content.backlog.taste.status")
        .recommendationFootprint(.heading)
    }
}
