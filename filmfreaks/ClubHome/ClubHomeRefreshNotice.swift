internal import SwiftUI

/// Same-context refresh is a small notice, not another competing content card.
struct ClubHomeRefreshNotice: View {
    @EnvironmentObject private var displaySettings: DisplaySettings
    @MovieDetailAccessibility private var accessibility
    @ClubHomeTheme private var colors

    var body: some View {
        HStack(alignment: .center, spacing: displaySettings.metrics.cardInnerSpacing) {
            if accessibility.reduceMotion {
                Image(systemName: "arrow.triangle.2.circlepath").accessibilityHidden(true)
            } else {
                ProgressView().controlSize(.small).accessibilityHidden(true)
            }
            Text("Club wird aktualisiert")
                .font(.subheadline.weight(.medium))
                .fixedSize(horizontal: false, vertical: true)
        }
        .foregroundStyle(colors.details)
        .padding(.horizontal, displaySettings.metrics.cardPadding + 6)
        .padding(.vertical, displaySettings.metrics.cardInnerSpacing)
        .accessibilityElement(children: .combine)
        .accessibilityHint("Verfügbare Inhalte bleiben bedienbar.")
        .accessibilityIdentifier("shell.club.loading")
    }
}
