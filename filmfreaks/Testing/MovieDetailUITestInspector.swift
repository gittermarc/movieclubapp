#if DEBUG
import Foundation
import Combine

/// A test-only content checkpoint. It observes published state; it never opens a
/// second editor, reads draft files or changes a movie to inspect a disclosure.
@MainActor
final class MovieDetailUITestInspector: ObservableObject {
    @Published private(set) var report = "Noch kein Vergleich"
    private var baseline: Snapshot?

    func capture(_ fixture: RatingDraftUITestFixture) {
        baseline = snapshot(fixture)
        report = "Ausgangszustand gesichert"
    }

    func compare(_ fixture: RatingDraftUITestFixture) {
        guard let baseline else {
            report = "Kontrollfehler"
            return
        }
        report = baseline == snapshot(fixture) ? "Filme, Bewertungen und Entwürfe unverändert" : "Inhalt wurde geändert"
    }

    private func snapshot(_ fixture: RatingDraftUITestFixture) -> Snapshot {
        var drafts: [RatingDraft] = []
        for movie in fixture.movieStore.movies + fixture.movieStore.backlogMovies {
            for member in fixture.userStore.users {
                guard let context = RatingDraftContextResolver.context(
                    groupId: fixture.movieStore.currentGroupId,
                    userGroupId: fixture.userStore.currentGroupId,
                    selectedUser: member, members: fixture.userStore.users,
                    movieId: movie.id, writeContext: fixture.movieStore.ratingWriteContext
                ), let draft = fixture.draftStore.latestDraft(key: context.key) else { continue }
                drafts.append(draft)
            }
        }
        return Snapshot(
            movies: fixture.movieStore.movies,
            backlog: fixture.movieStore.backlogMovies, drafts: drafts
        )
    }

    private nonisolated struct Snapshot: Equatable {
        let movies: [Movie]
        let backlog: [Movie]
        let drafts: [RatingDraft]
    }
}
#endif
