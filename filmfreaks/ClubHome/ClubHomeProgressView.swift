internal import SwiftUI

struct ClubHomeProgressView: View {
    let snapshot: ClubHomeSnapshot
    @Environment(\.appNavigation) private var navigate
    @EnvironmentObject private var displaySettings: DisplaySettings

    var body: some View {
        VStack(alignment: .leading, spacing: displaySettings.metrics.cardInnerSpacing + 4) {
            Divider()
            ClubHomeSectionTitle(title: "Euer Filmjahr")
            if !snapshot.sourceState.isCollectionAvailable {
                Text("Der Jahresfortschritt ist verfügbar, sobald eure Filmsammlung wieder geladen ist.")
                    .font(.subheadline).foregroundStyle(.secondary)
                    .accessibilityIdentifier("shell.club.goal-unavailable")
            } else if snapshot.sourceState.isLoading, snapshot.watchedMovieCount == 0 {
                Text("Der Jahresfortschritt wird vorbereitet.").foregroundStyle(.secondary)
            } else if snapshot.watchedMovieCount == 0 {
                Text("Mit eurem ersten gesehenen Film beginnt euer Filmjahr.")
                    .font(.subheadline).foregroundStyle(.secondary)
            } else if snapshot.undatedMovieCount == snapshot.watchedMovieCount {
                Text("Für eure gesehenen Filme fehlt noch das Sehdatum. Damit lassen sie sich keinem Filmjahr zuordnen.")
                    .font(.subheadline).foregroundStyle(.secondary)
            } else {
                yearlyProgress
            }
            Button("Jahresziel ansehen", systemImage: "target") { open(.goals) }
                .buttonStyle(.bordered)
                .accessibilityIdentifier("shell.club.yearly-goal")
            if snapshot.sourceState.isCollectionAvailable, let insight = snapshot.insight {
                Divider()
                ClubHomeInsightView(insight: insight) { open(.tasteDynamics) }
            }
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    private var yearlyProgress: some View {
        VStack(alignment: .leading, spacing: displaySettings.metrics.cardInnerSpacing) {
            let goal = snapshot.yearlyGoal
            Text(goal.watchedCount == 1
                 ? "Ein gesehener Film im Jahr \(String(goal.year))"
                 : "\(goal.watchedCount) gesehene Filme im Jahr \(String(goal.year))")
                .font(.headline)
            if goal.isSuggestedDefault {
                Text("Zielvorschlag: \(goal.target) Filme. Legt euer eigenes Jahresziel in der Statistik fest.")
                    .font(.subheadline).foregroundStyle(.secondary)
            } else {
                ProgressView(value: goal.progress)
                    .accessibilityLabel("Jahresziel \(String(goal.year))")
                    .accessibilityValue("\(goal.watchedCount) von \(goal.target) Filmen")
                Text("Euer Jahresziel: \(goal.target) Filme")
                    .font(.subheadline).foregroundStyle(.secondary)
            }
            if snapshot.undatedMovieCount > 0 {
                Text(snapshot.undatedMovieCount == 1
                     ? "Ein Film ohne Sehdatum ist nicht zugeordnet."
                     : "\(snapshot.undatedMovieCount) Filme ohne Sehdatum sind nicht zugeordnet.")
                    .font(.caption).foregroundStyle(.secondary)
            }
        }
    }

    private func open(_ action: ClubHomeAction) {
        navigate(.club(.init(context: snapshot.context, action: action)))
    }
}

private struct ClubHomeInsightView: View {
    let insight: ClubHomeInsight
    let onOpen: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Ein Blick auf euren Geschmack").font(.headline).accessibilityAddTraits(.isHeader)
            ClubHomeActionRow(action: onOpen) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(description).font(.subheadline)
                    Text(sampleDescription).font(.caption).foregroundStyle(.secondary)
                    Label("Geschmacksdynamik ansehen", systemImage: "chart.xyaxis.line")
                        .font(.subheadline).foregroundStyle(.tint)
                }
            }
            .accessibilityIdentifier("shell.club.insight")
        }
    }

    private var description: String {
        switch insight {
        case .tasteTwins(let pair):
            return "\(pair.firstReviewerName) und \(pair.secondReviewerName) sind eure Geschmackszwillinge."
        case .frictionPair(let pair):
            return "\(pair.firstReviewerName) und \(pair.secondReviewerName) liegen mit ihren Bewertungen am weitesten auseinander."
        case .strictestReviewer(let reviewer):
            return "\(reviewer.reviewerName) bewertet im Gruppenvergleich am strengsten."
        case .mostGenerousReviewer(let reviewer):
            return "\(reviewer.reviewerName) bewertet im Gruppenvergleich am großzügigsten."
        case .hotTakeReviewer(let reviewer):
            return "\(reviewer.reviewerName) hat \(reviewer.hotTakeCount) Hot Takes unter \(reviewer.comparableRatingsCount) vergleichbaren Bewertungen."
        }
    }

    private var sampleDescription: String {
        switch insight {
        case .tasteTwins, .frictionPair:
            return "Basis: \(insight.sampleCount) gemeinsam bewertete Filme."
        case .strictestReviewer, .mostGenerousReviewer, .hotTakeReviewer:
            return "Basis: \(insight.sampleCount) mit der Gruppe vergleichbare Bewertungen."
        }
    }
}
