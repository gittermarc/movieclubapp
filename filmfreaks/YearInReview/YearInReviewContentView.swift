import Foundation
internal import SwiftUI

/// The destination validates the scope and generation before handing over a phase or action.
struct YearInReviewContentView: View {
    let phase: YearInReviewPhase
    let onSelect: (Int) -> Void
    let onRetry: () -> Void
    @EnvironmentObject private var displaySettings: DisplaySettings

    var body: some View {
        ScrollView {
            YearInReviewPageView(phase: phase, onSelect: onSelect, onRetry: onRetry)
                .appSectionReadableWidth()
                .padding()
        }
        .background(Color(.systemGroupedBackground).ignoresSafeArea())
        .fontDesign(displaySettings.preferredFontDesign)
        .accessibilityIdentifier("yearInReview.scroll")
    }
}

/// Keep the intrinsic content separately measurable at large text sizes.
struct YearInReviewPageView: View {
    let phase: YearInReviewPhase
    let onSelect: (Int) -> Void
    let onRetry: () -> Void
    @EnvironmentObject private var displaySettings: DisplaySettings
    @MovieDetailAccessibility private var accessibility

    var body: some View {
        VStack(alignment: .leading, spacing: displaySettings.metrics.rowHStackSpacing) {
            switch phase {
            case .loading:
                HStack(spacing: displaySettings.metrics.cardInnerSpacing) {
                    if accessibility.reduceMotion {
                        Image(systemName: "hourglass").accessibilityHidden(true)
                    } else {
                        ProgressView().accessibilityHidden(true)
                    }
                    Text("Wird berechnet")
                        .accessibilityIdentifier("yearInReview.loading")
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            case .unavailable:
                unavailable
            case .ready(let snapshot):
                YearInReviewSummaryView(snapshot: snapshot, onSelect: onSelect)
                if snapshot.report.totals.filmCount > 0 {
                    YearInReviewMonthsView(report: snapshot.report)
                    YearInReviewScoresView(snapshot: snapshot)
                    YearInReviewCommunityView(snapshot: snapshot)
                }
            }
        }
        .lineLimit(nil)
        .fixedSize(horizontal: false, vertical: true)
    }

    private var unavailable: some View {
        VStack(alignment: .leading, spacing: displaySettings.metrics.rowHStackSpacing) {
            Text("Daten nicht verfügbar")
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("yearInReview.unavailable")
            Text("Die Filme und Mitglieder eurer Gruppe lassen sich gerade nicht zuverlässig zuordnen.")
            Button(action: onRetry) {
                Text("Erneut versuchen")
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
            .buttonStyle(.bordered)
            .accessibilityIdentifier("yearInReview.retry")
            .accessibilityHint("Prüft die auf diesem Gerät verfügbaren Daten erneut.")
        }
        .padding(displaySettings.metrics.cardPadding)
        .statsCardSurface()
    }
}
