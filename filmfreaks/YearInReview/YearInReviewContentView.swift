import Foundation
internal import SwiftUI

/// The destination validates the scope and generation before handing over a phase or action.
struct YearInReviewContentView: View {
    let phase: YearInReviewPhase
    let onSelect: (Int) -> Void
    let onRetry: () -> Void
    let profile: YearInReviewProfile?
    let personal: YearInReviewPersonalSnapshot?
    let isPersonalRequested: Bool
    let onPerspective: (YearInReviewPerspective) -> Void
    var onOpenCard: (() -> Void)? = nil
    @EnvironmentObject private var displaySettings: DisplaySettings

    var body: some View {
        ScrollView {
            YearInReviewPageView(phase: phase, onSelect: onSelect, onRetry: onRetry,
                                 profile: profile, personal: personal,
                                 isPersonalRequested: isPersonalRequested, onPerspective: onPerspective,
                                 onOpenCard: onOpenCard)
                .yearInReviewFootprint(.page)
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
    var profile: YearInReviewProfile? = nil
    var personal: YearInReviewPersonalSnapshot? = nil
    var isPersonalRequested = false
    var onPerspective: (YearInReviewPerspective) -> Void = { _ in }
    var onOpenCard: (() -> Void)? = nil
    @EnvironmentObject private var displaySettings: DisplaySettings
    @MovieDetailAccessibility private var accessibility

    var body: some View {
        VStack(alignment: .leading, spacing: displaySettings.metrics.rowHStackSpacing) {
            switch phase {
            case .loading:
                loading
            case .unavailable:
                unavailable
            case .ready(let snapshot):
                let mine = profile != nil && (isPersonalRequested || personal != nil)
                YearInReviewSummaryView(snapshot: snapshot, onSelect: onSelect, profile: profile,
                                        perspective: mine ? .personal : .club, onPerspective: onPerspective)
                if mine {
                    if let personal, personal.report.memberID == profile?.id,
                       personal.report.scope == snapshot.report.scope,
                       personal.report.libraryRevision == snapshot.report.libraryRevision,
                       personal.report.year == snapshot.report.year {
                        YearInReviewPersonalView(snapshot: personal, onOpenCard: onOpenCard)
                    } else {
                        loading
                    }
                } else {
                    if snapshot.report.totals.filmCount > 0, let onOpenCard {
                        YearInReviewCardEntry(open: onOpenCard)
                    }
                    if let comparison = snapshot.comparison {
                        YearInReviewComparisonView(comparison: comparison)
                    }
                    if snapshot.report.totals.filmCount > 0 {
                        YearInReviewMonthsView(report: snapshot.report)
                        YearInReviewScoresView(snapshot: snapshot)
                        YearInReviewCommunityView(snapshot: snapshot)
                    }
                }
            }
        }
        .lineLimit(nil)
        .fixedSize(horizontal: false, vertical: true)
    }

    private var loading: some View {
        HStack(spacing: displaySettings.metrics.cardInnerSpacing) {
            if accessibility.reduceMotion {
                Image(systemName: "hourglass").accessibilityHidden(true)
            } else {
                ProgressView().accessibilityHidden(true)
            }
            Text("Wird berechnet")
                .accessibilityIdentifier("yearInReview.loading")
                .yearInReviewFootprint(.loading)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var unavailable: some View {
        VStack(alignment: .leading, spacing: displaySettings.metrics.rowHStackSpacing) {
            Text("Daten nicht verfügbar")
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("yearInReview.unavailable")
                .yearInReviewFootprint(.unavailable)
            Text("Die Filme und Mitglieder eurer Gruppe lassen sich gerade nicht zuverlässig zuordnen.")
            Button(action: onRetry) {
                Text("Erneut versuchen")
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
            .buttonStyle(.bordered)
            .accessibilityIdentifier("yearInReview.retry")
            .yearInReviewFootprint(.retry)
            .accessibilityHint("Prüft die auf diesem Gerät verfügbaren Daten erneut.")
        }
        .padding(displaySettings.metrics.cardPadding)
        .statsCardSurface()
    }
}
