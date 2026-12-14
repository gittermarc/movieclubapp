#if DEBUG
internal import SwiftUI

/// Opt-in navigation to the real detail screens using the existing isolated
/// persistence fixture. The ordinary draft/relaunch fixture remains unchanged.
@MainActor
struct MovieDetailUITestGallery: View {
    @ObservedObject var fixture: RatingDraftUITestFixture
    // The fixture owns the store but does not forward changes to either list.
    @EnvironmentObject private var movieStore: MovieStore
    @StateObject private var inspector = MovieDetailUITestInspector()
    @State private var openedURL = "Noch kein externer Link"

    var body: some View {
        NavigationStack {
            List {
                Text("Offline-Detailtest").accessibilityIdentifier("movie.detail.fixture.ready")
                NavigationLink("Film aus Gesehen", value: MovieDetailUITestRoute.collection)
                    .accessibilityIdentifier("movie.detail.fixture.openCollection")
                NavigationLink("Film aus Backlog", value: MovieDetailUITestRoute.backlog)
                    .accessibilityIdentifier("movie.detail.fixture.openBacklog")
                NavigationLink("TMDb-Suchergebnis", value: MovieDetailUITestRoute.search)
                    .accessibilityIdentifier("movie.detail.fixture.openSearch")
                Text(inspector.report).accessibilityIdentifier("movie.detail.fixture.report")
                Text("Gesehen: \(movieStore.movies.count)")
                    .accessibilityIdentifier("movie.detail.fixture.watchedCount")
                Text("Backlog: \(movieStore.backlogMovies.count)")
                    .accessibilityIdentifier("movie.detail.fixture.backlogCount")
                Text(openedURL).accessibilityIdentifier("movie.detail.fixture.openedURL")
            }
            .navigationTitle("Filmdetailtest")
            .navigationDestination(for: MovieDetailUITestRoute.self) { route in
                MovieDetailUITestDestination(route: route, fixture: fixture, inspector: inspector)
            }
        }
        .environment(\.movieDetailPresentationOverrides, MovieDetailPresentationOverrides(
            person: { id, name, role in
                AnyView(MovieDetailUITestExternalDestination(
                    title: name, detail: "Person \(id): \(role ?? "Ohne Rolle")",
                    identifier: "movie.detail.fixture.personDestination"
                ))
            },
            trailer: { url in
                AnyView(MovieDetailUITestExternalDestination(
                    title: "Trailer", detail: url.absoluteString,
                    identifier: "movie.detail.fixture.trailerDestination"
                ))
            }
        ))
        .environment(\.openURL, OpenURLAction { url in
            openedURL = url.absoluteString
            return .handled
        })
    }
}

nonisolated enum MovieDetailUITestRoute: Hashable { case collection, backlog, search }
#endif
