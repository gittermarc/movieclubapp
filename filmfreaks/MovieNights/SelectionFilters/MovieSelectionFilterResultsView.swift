import Foundation
internal import SwiftUI

struct MovieSelectionFilterResultsView: View {
    @MovieNightTheme private var theme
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
                        .font(.footnote).foregroundStyle(theme.metadata)
                    if session.state.streaming.enabled {
                        Text("Streaming-Verfügbarkeit: TMDb / JustWatch. Angebote gelten nur für das ausdrücklich gewählte Land und sind keine Aussage über Abos der Gruppe.")
                            .font(.footnote).foregroundStyle(theme.metadata)
                        NavigationLink("TMDb & Datenschutz") { TMDbAttributionPrivacyView() }
                    }
                    if onlyUnknown {
                        Text(session.state.includeUnknown ? "Ungeprüfte sind ausdrücklich im Trefferpool enthalten." : "Ungeprüfte sind nicht im Trefferpool enthalten.")
                            .font(.footnote)
                    }
                }
                .movieNightRow()
                ForEach(rows, id: \.movieId) { movie in
                    let evaluation = session.evaluation(for: movie.movieId)
                    VStack(alignment: .leading, spacing: 6) {
                        Text(movie.title).font(.headline)
                        Text(movie.year).font(.footnote).foregroundStyle(theme.metadata)
                        Text(statusTitle(evaluation.status)).font(.subheadline.bold())
                        ForEach(Array(evaluation.reasons.enumerated()), id: \.offset) { _, reason in
                            Text(reason).font(.callout)
                        }
                        if let freshness = evaluation.freshnessDescription {
                            Text(freshness).font(.footnote).foregroundStyle(theme.metadata)
                        }
                        if session.state.streaming.enabled,
                           let url = session.providerFacts(for: movie.movieId)?.sourceURL {
                            Link(destination: url) { Label("Angebote bei TMDb / JustWatch", systemImage: "safari") }
                                .frame(minHeight: 44, alignment: .leading)
                        }
                    }
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityElement(children: .combine)
                    .movieNightRow()
                }
                if rows.isEmpty {
                    Text("Keine ungeprüften Filme in dieser Auswahl.")
                        .foregroundStyle(theme.metadata)
                        .movieNightRow()
                }
            }
            .movieNightList()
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
