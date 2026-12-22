import Foundation
internal import SwiftUI

/// Shared presentation for every planning source. It only changes local state.
struct MovieSelectionFilterControls: View {
    @MovieNightTheme private var theme
    @ObservedObject var session: MovieSelectionFilterSession
    let movies: [Movie]
    let candidateRefs: [MovieNightMovieRef]?
    let searchText: String
    @State private var showsFilters = false
    @State private var showsResults = false
    @State private var onlyUnknown = true

    init(session: MovieSelectionFilterSession, movies: [Movie], candidateRefs: [MovieNightMovieRef]? = nil,
         searchText: String = "") {
        self.session = session
        self.movies = movies
        self.candidateRefs = candidateRefs
        self.searchText = searchText
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Button { showsFilters = true } label: {
                Label(session.state.activeCount == 0 ? "Filme filtern" : "Filme filtern (\(session.state.activeCount))",
                      systemImage: "line.3.horizontal.decrease.circle")
                    .frame(minHeight: 44, alignment: .leading)
            }
            .accessibilityIdentifier("movieNight.selection.filters")
            if session.state.isActive {
                Text(session.state.summary).font(.subheadline)
                    .fixedSize(horizontal: false, vertical: true)
                Text("\(session.poolIDs.count) im Trefferpool · \(session.unknownIDs.count) ungeprüft")
                    .font(.footnote).foregroundStyle(theme.metadata)
                if let message = session.state.validationMessage {
                    Label(message, systemImage: "exclamationmark.triangle")
                        .font(.callout).fixedSize(horizontal: false, vertical: true)
                }
                if let notice = session.decisionNotice {
                    Text(notice).font(.footnote).foregroundStyle(theme.metadata)
                        .fixedSize(horizontal: false, vertical: true)
                }
                if !session.unknownIDs.isEmpty {
                    Button("Ungeprüfte anzeigen (\(session.unknownIDs.count))") {
                        onlyUnknown = true; showsResults = true
                    }.frame(minHeight: 44, alignment: .leading)
                }
                MovieSelectionEnrichmentControls(session: session)
                Button("Prüfergebnisse") { onlyUnknown = false; showsResults = true }
                    .frame(minHeight: 44, alignment: .leading)
                if session.poolIDs.isEmpty {
                    Text(session.unknownIDs.isEmpty ? "Keine passenden Filme" : "Noch nicht genug Daten")
                        .font(.subheadline.bold())
                    Text(session.unknownIDs.isEmpty
                         ? "Ändere die Filter oder setze sie zurück."
                         : "Ungeprüfte Filme sind separat aufgeführt. Du kannst sie im Filter ausdrücklich einbeziehen.")
                        .font(.footnote).foregroundStyle(theme.metadata)
                }
                Button("Filter zurücksetzen") { session.state = MovieSelectionFilterState() }
                    .frame(minHeight: 44, alignment: .leading)
            }
            if session.isLoading {
                Label("Lokale Cachewerte werden gelesen", systemImage: "clock")
                    .font(.footnote).foregroundStyle(theme.metadata)
            }
        }
        .onAppear { session.setSearchText(searchText) }
        .onChange(of: searchText) { _, value in session.setSearchText(value) }
        .sheet(isPresented: $showsFilters) {
            MovieSelectionFilterDialog(session: session)
        }
        .sheet(isPresented: $showsResults) {
            MovieSelectionFilterResultsView(session: session,
                refs: candidateRefs ?? movies.map(MovieNightMovieRef.init(movie:)), onlyUnknown: onlyUnknown)
        }
        .onChange(of: session.activationRevision) { _, _ in
            showsFilters = false
            showsResults = false
        }
    }
}
