import Foundation
internal import SwiftUI

struct MovieSelectionEnrichmentControls: View {
    @MovieNightTheme private var theme
    @ObservedObject var session: MovieSelectionFilterSession
    @ObservedObject private var model: MovieSelectionEnrichmentModel

    init(session: MovieSelectionFilterSession) {
        self.session = session
        model = session.enrichment
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if model.isRunning {
                ProgressView(value: Double(model.completed), total: Double(max(1, model.total))) {
                    Text("Datenprüfung: \(model.completed) von \(model.total) Filmen")
                }
                .accessibilityValue("\(model.completed) von \(model.total)")
                Button(model.isCancelling ? "Prüfung wird beendet" : "Prüfung abbrechen") {
                    model.cancelKeepingCompletedResults()
                }
                .frame(minHeight: 44)
                .disabled(model.isCancelling)
            } else {
                if model.hasStarted {
                    Text(model.wasCancelled
                         ? "Prüfung abgebrochen. Bereits geladene Daten bleiben verwendbar."
                         : "Runde beendet: \(model.completed) von \(model.total) Filmen geprüft.")
                        .font(.footnote)
                }
                if session.remainingMetadataCount > 0 {
                    Button(model.hasStarted ? "Weitere 20 prüfen" : "Fehlende Daten prüfen") {
                        session.checkMissingMetadata()
                    }
                    .frame(minHeight: 44, alignment: .leading)
                    .disabled(!session.canCheckMetadata)
                    .accessibilityIdentifier("movieNight.selection.checkMetadata")
                    Text("Höchstens 20 verschiedene Filme aus dieser Quelle und Suche, nach Titel geordnet. Danach stoppt die Prüfung.")
                        .font(.footnote).foregroundStyle(theme.metadata)
                }
                if model.failureCount > 0 {
                    Text("\(model.failureCount) Filme konnten nicht vollständig geprüft werden.")
                        .font(.footnote.bold())
                    ForEach(model.failureMessages, id: \.self) { message in
                        Text(message).font(.footnote).fixedSize(horizontal: false, vertical: true)
                    }
                    if let retryAfter = model.retryAfter {
                        Text("Erneut frühestens \(retryAfter.formatted(date: .omitted, time: .standard)).")
                            .font(.footnote).foregroundStyle(theme.metadata)
                    }
                    if model.hasRetryCandidates {
                        Button("Fehlgeschlagene einmal erneut prüfen") { session.checkMissingMetadata(retry: true) }
                            .frame(minHeight: 44, alignment: .leading)
                            .disabled(!session.canRetryMetadata)
                    }
                }
            }
        }
        .accessibilityElement(children: .contain)
    }
}
