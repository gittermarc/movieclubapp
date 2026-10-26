import Foundation
internal import SwiftUI

struct MovieSelectionFilterResultsView: View {
    @ObservedObject var session: MovieSelectionFilterSession
    let refs: [MovieNightMovieRef]
    let onlyUnknown: Bool
    @Environment(\.dismiss) private var dismiss

    private var rows: [MovieNightMovieRef] {
        var seen = Set<UUID>()
        let unknownIDs = onlyUnknown ? session.unknownIDs : []
        return refs.filter { movie in
            seen.insert(movie.movieId).inserted && (!onlyUnknown || unknownIDs.contains(movie.movieId))
        }
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Text("Werte aus Filmsammlung und Metadatencache. Fehlende Daten werden ausschließlich durch eine ausdrücklich gestartete Prüfung nachgeladen; der angezeigte Zeitpunkt beschreibt den gespeicherten Stand.")
                        .font(.footnote).foregroundStyle(.secondary)
                    if onlyUnknown {
                        Text(session.state.includeUnknown ? "Ungeprüfte sind ausdrücklich im Trefferpool enthalten." : "Ungeprüfte sind nicht im Trefferpool enthalten.")
                            .font(.footnote)
                    }
                }
                ForEach(rows, id: \.movieId) { movie in
                    let evaluation = session.evaluation(for: movie.movieId)
                    VStack(alignment: .leading, spacing: 6) {
                        Text(movie.title).font(.headline)
                        Text(movie.year).font(.footnote).foregroundStyle(.secondary)
                        Text(statusTitle(evaluation.status)).font(.subheadline.bold())
                        ForEach(Array(evaluation.reasons.enumerated()), id: \.offset) { _, reason in
                            Text(reason).font(.callout)
                        }
                        if let freshness = evaluation.freshnessDescription {
                            Text(freshness).font(.footnote).foregroundStyle(.secondary)
                        }
                    }
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityElement(children: .combine)
                }
                if rows.isEmpty { Text("Keine ungeprüften Filme in dieser Auswahl.") }
            }
            .navigationTitle(onlyUnknown ? "Ungeprüfte Filme" : "Prüfergebnisse")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Fertig") { dismiss() } } }
        }
    }

    private func statusTitle(_ status: MovieSelectionFilterStatus) -> String {
        switch status {
        case .matching: return "Passend"
        case .notMatching: return "Passt nicht"
        case .unknown: return "Noch nicht prüfbar"
        }
    }
}
