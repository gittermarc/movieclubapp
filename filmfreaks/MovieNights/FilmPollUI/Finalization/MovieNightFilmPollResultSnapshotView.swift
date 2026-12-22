import Foundation
internal import SwiftUI

/// The bound result is historical evidence. The live event remains a separate
/// value, including after a later manual change or deletion.
struct MovieNightFilmPollResultSnapshotView: View {
    @MovieNightTheme private var theme
    @Environment(\.dynamicTypeSize) private var textSize
    @Environment(\.layoutDirection) private var direction
    let plan: MovieNightPollFinalizationPlan
    let event: MovieNightEvent?
    let phase: MovieNightPollFinalizationRecord.Phase?
    let resolved: Bool
    @EnvironmentObject private var displaySettings: DisplaySettings

    var body: some View {
        if let decision = plan.filmDecision {
            VStack(alignment: .leading, spacing: 10) {
                Label("Festgehaltenes Abstimmungsergebnis", systemImage: "checkmark.seal")
                    .font(.headline).accessibilityAddTraits(.isHeader)
                Text(MovieNightFilmPollComparison.movieLabel(decision.selectedMovie))
                    .font(.title3.bold())
                    .foregroundStyle(theme.palette?.accent ?? .primary)
                Text(decision.method.title).font(.subheadline.bold())
                Text(assignmentMessage).font(.callout)
                Text("Ergebnis vom \(plan.requestedAt.formatted(date: .abbreviated, time: .shortened))")
                    .font(.caption).foregroundStyle(theme.metadata)
                Text("Festgehaltener Stimmenstand").font(.subheadline.bold())
                ForEach(decision.evaluation.options, id: \.option.id) { count in
                    MovieNightAdaptiveRow(primaryMinimum: 160, spacing: 8,
                        forceVertical: textSize.isAccessibilitySize, direction: direction) {
                        Text(MovieNightFilmPollComparison.movieLabel(count.option.movieRef))
                        Text("\(count.votes) Stimmen").monospacedDigit()
                    }
                    .font(.callout)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityElement(children: .combine)
                }
                Text("\(decision.evaluation.respondedMemberIDs.count) geantwortet · \(decision.evaluation.openMemberIDs.count) offen zum Entscheidungszeitpunkt. Spätere Stimmen ändern dieses Ergebnis nicht.")
                    .font(.caption).foregroundStyle(theme.metadata)
                if let event, event.suggestedMovie != decision.selectedMovie {
                    Text("Aktueller Filmabend: \(event.suggestedMovie.map(MovieNightFilmPollComparison.movieLabel) ?? "kein Film vorgeschlagen"). Das historische Abstimmungsergebnis bleibt bestehen.")
                        .font(.callout)
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            .padding(displaySettings.metrics.cardPadding).movieNightCardSurface()
            .accessibilityIdentifier("movieNight.filmPoll.resultSnapshot")
        }
    }

    private var assignmentMessage: String {
        guard event != nil else { return "Der Zielabend ist nicht mehr vorhanden. Er wird nicht rekonstruiert. Das Ergebnis bleibt als Historie erhalten." }
        if resolved || event.map({ (try? plan.hasAppliedProof($0)) == true }) == true {
            return "Dem bestehenden Filmabend zugeordnet. Eine spätere manuelle Änderung wird durch die Abstimmung nicht zurückgesetzt."
        }
        if let phase, phase >= .eventCommitted { return "Lokal dem Filmabend zugeordnet · Bestätigung der Synchronisation noch ausstehend." }
        return "Noch nicht dem Filmabend zugeordnet. Prüfe den aktuellen Zielabend und bestätige eine erneute Anwendung ausdrücklich."
    }
}
