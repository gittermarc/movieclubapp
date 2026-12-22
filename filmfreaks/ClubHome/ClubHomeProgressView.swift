internal import SwiftUI

struct ClubHomeProgressView: View {
    let snapshot: ClubHomeSnapshot
    @Environment(\.appNavigation) private var navigate
    @EnvironmentObject private var displaySettings: DisplaySettings
    @ClubHomeTheme private var colors

    var body: some View {
        VStack(alignment: .leading, spacing: displaySettings.metrics.cardInnerSpacing + 4) {
            ClubHomeSectionTitle(title: "Euer Filmjahr")
            if !snapshot.sourceState.isCollectionAvailable {
                Text("Der Jahresfortschritt ist verfügbar, sobald eure Filmsammlung wieder geladen ist.")
                    .font(.subheadline).foregroundStyle(colors.details)
                    .accessibilityIdentifier("shell.club.goal-unavailable")
            } else if snapshot.sourceState.isLoading, snapshot.watchedMovieCount == 0 {
                Text("Der Jahresfortschritt wird vorbereitet.").foregroundStyle(colors.details)
            } else if snapshot.watchedMovieCount == 0 {
                Text("Mit eurem ersten gesehenen Film beginnt euer Filmjahr.")
                    .font(.subheadline).foregroundStyle(colors.details)
            } else if snapshot.undatedMovieCount == snapshot.watchedMovieCount {
                Text("Für eure gesehenen Filme fehlt noch das Sehdatum. Damit lassen sie sich keinem Filmjahr zuordnen.")
                    .font(.subheadline).foregroundStyle(colors.details)
            } else {
                ClubHomeYearlySummaryView(goal: snapshot.yearlyGoal, undatedMovieCount: snapshot.undatedMovieCount)
            }
            ClubHomeSecondaryButton(title: "Jahresziel ansehen", systemImage: "target") { open(.goals) }
                .accessibilityIdentifier("shell.club.yearly-goal")
            yearInReview
            if snapshot.sourceState.isCollectionAvailable, let insight = snapshot.insight {
                ClubHomeDivider()
                ClubHomeInsightView(insight: insight) { open(.tasteDynamics) }
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .modifier(ClubHomeSurface())
    }

    @ViewBuilder
    private var yearInReview: some View {
        let available = snapshot.sourceState.canOpenYearInReview(in: snapshot.context)
        ClubHomeSecondaryButton(title: "Jahresrückblick", systemImage: "calendar.badge.clock") {
            open(.yearInReview)
        }
        .disabled(!available)
        .accessibilityIdentifier("shell.club.yearInReview")
        .accessibilityHint(Text(verbatim: available
            ? "Öffnet „Unser Jahr“ in der Statistik. Dort könnt ihr auch frühere Jahre wählen."
            : ClubHomeSourceState.yearInReviewUnavailable))
        if !available {
            Text(ClubHomeSourceState.yearInReviewUnavailable)
                .font(.subheadline)
                .foregroundStyle(colors.details)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("shell.club.yearInReview.unavailable")
        }
    }

    private func open(_ action: ClubHomeAction) {
        navigate(.club(.init(context: snapshot.context, action: action)))
    }
}
