#if DEBUG
import Foundation
import Combine
internal import SwiftUI

/// Uses the actual detail view, editor and JSON draft persistence with isolated data.
/// No live store, remote notification registration or TMDb request is started.
@MainActor
struct RatingDraftUITestFixtureRoot: View {
    @StateObject private var fixture = RatingDraftUITestFixture()

    var body: some View {
        RatingDraftUITestMovieList(
            movieStore: fixture.movieStore,
            draftStore: fixture.draftStore,
            failureMessage: fixture.failureMessage
        )
        .environmentObject(fixture.movieStore)
        .environmentObject(fixture.userStore)
        .environmentObject(fixture.displaySettings)
    }
}

@MainActor
private final class RatingDraftUITestFixture: ObservableObject {
    let movieStore: MovieStore
    let userStore: UserStore
    let displaySettings: DisplaySettings
    let draftStore: RatingDraftStore
    let failureMessage: String?

    init() {
        let rootURL = RatingDraftUITestConfiguration.rootURL
        let defaults = RatingDraftUITestConfiguration.defaults
        let persistence = PersistenceManager(baseDir: rootURL, userDefaults: defaults)
        var preparationError: String?
        do {
            if try persistence.loadMoviesStrict(groupId: nil).isEmpty {
                try persistence.saveMoviesImmediately([Self.movie], groupId: nil)
            }
        } catch {
            preparationError = error.localizedDescription
        }
        let dependencies = MovieStoreDependencies(
            persistence: persistence,
            defaults: defaults,
            networkIsAvailable: { false },
            automaticallyStartCloudSync: false
        )
        self.movieStore = MovieStore(useCloud: false, dependencies: dependencies)
        self.userStore = UserStore(testUsers: [Self.member], selectedUser: Self.member)
        self.displaySettings = DisplaySettings(defaults: defaults)
        self.draftStore = RatingDraftStore(rootURL: rootURL)
        self.failureMessage = preparationError
    }

    static let movieID = UUID(uuidString: "ACBAE11B-5771-45BC-A658-C6BC9BD88194")!
    private static let member = User(
        id: UUID(uuidString: "A69E9B74-0190-42AA-9CA8-47E5632FB08C")!,
        name: "Offline-Testmitglied"
    )
    private static var movie: Movie {
        Movie(
            id: movieID,
            title: "Entwurf fortsetzen",
            year: "2026",
            watchedDate: Date(timeIntervalSince1970: 1_760_000_000)
        )
    }
}

@MainActor
private struct RatingDraftUITestMovieList: View {
    @ObservedObject var movieStore: MovieStore
    let draftStore: RatingDraftStore
    let failureMessage: String?
    @State private var showMovie = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                if let failureMessage {
                    Text(failureMessage)
                        .accessibilityIdentifier("rating.fixture.failure")
                } else {
                    Text("Offline-Test")
                        .accessibilityIdentifier("rating.fixture.ready")
                    Button("Film öffnen") { showMovie = true }
                        .accessibilityIdentifier("rating.fixture.openMovie")
                    Text("Abgegebene Bewertungen: \(movieStore.movies.first?.ratings.count ?? 0)")
                        .accessibilityIdentifier("rating.fixture.ratingCount")
                }
            }
            .navigationTitle("Entwurfstest")
            .navigationDestination(isPresented: $showMovie) {
                if let snapshot = movieStore.movies.first(where: { $0.id == RatingDraftUITestFixture.movieID }) {
                    MovieDetailView(
                        movie: Binding(
                            get: {
                                movieStore.movies.first(where: { $0.id == snapshot.id }) ?? snapshot
                            },
                            set: { updated in
                                guard let index = movieStore.movies.firstIndex(where: { $0.id == snapshot.id }) else { return }
                                movieStore.movies[index] = updated
                            }
                        ),
                        isBacklog: false,
                        draftStore: draftStore
                    )
                } else {
                    ContentUnavailableView("Film nicht verfügbar", systemImage: "film")
                }
            }
        }
    }
}
#endif
