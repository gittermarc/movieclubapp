import Foundation
internal import SwiftUI

/// Always render the prepared plan, including the exact note that will be
/// copied. The current mutable question cannot change this confirmation.
struct MovieNightPollDecisionPreview: View {
    let plan: MovieNightPollFinalizationPlan
    let times: MovieNightPollTimes
    let reviewing: Bool
    let complete: Bool
    let resuming: Bool
    @EnvironmentObject private var display: DisplaySettings
    @MovieNightTheme private var theme

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title).font(.title2.bold()).accessibilityAddTraits(.isHeader)
            if let option = plan.selectedDateOption {
                VStack(alignment: .leading, spacing: 8) {
                    MovieNightPollTimeText(time: times.label(for: option)).font(.headline)
                        .accessibilityIdentifier("movieNight.poll.finalize.selectedTime")
                    if let count = plan.evaluation?.options.first(where: { $0.option.id == option.id }) {
                        Text(count.decisionRank).font(.subheadline.bold()).foregroundStyle(theme.accent)
                        Text(MovieNightPollComparison.savedTotals(count)).font(.callout)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(display.metrics.cardPadding).movieNightCardSurface()
            }
            if complete {
                Text("Die Mitglieder sagen für diesen Filmabend separat zu.")
            } else if resuming {
                Text("Die Auswahl ist an diesen Auftrag gebunden. Fortsetzen prüft denselben Filmabend. Bereits angenommene Schritte bleiben erhalten.")
            } else {
                Text("Es entsteht ein festgelegter Filmabend. Die Mitglieder antworten für diesen Abend erneut.")
                Text("Auch deine Teilnahme bleibt offen. Der Film wird später gewählt.")
                    .font(.callout).foregroundStyle(theme.metadata)
            }
            if let note = plan.resultEvent.note {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Notiz zum Filmabend").font(.subheadline.bold())
                    Text(verbatim: note)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(display.metrics.cardPadding).movieNightInsetSurface()
            }
            if !reviewing {
                MovieNightPollFinalizationSnapshotView(plan: plan, times: times)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    private var title: String {
        if complete { return "Termin festgelegt" }
        if reviewing { return resuming ? "Übernahme prüfen" : "Diesen Termin festlegen?" }
        return "Übernahme ausstehend"
    }
}
