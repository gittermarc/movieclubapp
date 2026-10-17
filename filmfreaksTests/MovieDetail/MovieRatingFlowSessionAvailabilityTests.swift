import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieRatingFlowSessionAvailabilityTests {
    @Test func sortingAndCloudRefreshResolveTheRequestedIDAndKeepFreshMetadataOnSave() async throws {
        let fixture = try MovieRatingIntegrationFixture()
        defer { fixture.cleanup() }
        let otherMovie = Movie(title: "Zweiter Film", year: "2025")
        try fixture.persistence.saveMoviesImmediately([otherMovie, fixture.movie], groupId: nil)
        let movies = fixture.makeStore()
        let users = fixture.makeFlowUsers()
        let drafts = fixture.makeFlowDraftStore()
        let session = fixture.makeFlowSession(movieStore: movies, draftStore: drafts)
        await session.activate(movieStore: movies, userStore: users)
        session.editor.editComment("Bewertung gehört weiterhin zu Arrival")
        movies.movies.reverse()
        var refreshed = fixture.movie
        refreshed.title = "Arrival – aktualisierte Metadaten"
        refreshed.genres = ["Science-Fiction"]
        fixture.loader.movieSnapshot = MovieStoreCloudMovieSnapshot(
            entries: [CloudMovieEntry(movie: otherMovie, isBacklog: false), CloudMovieEntry(movie: refreshed, isBacklog: false)],
            deletedMovieIDs: [], isFullSnapshot: true
        )

        await movies.loadFromCloud()
        session.refresh(movieStore: movies, userStore: users)
        let result = await session.save(movieStore: movies, userStore: users)

        #expect(result == .savedPendingSync)
        #expect(session.movie(in: movies)?.id == fixture.movie.id)
        let stored = try #require(movies.movies.first(where: { $0.id == fixture.movie.id }))
        #expect(stored.title == refreshed.title)
        #expect(stored.genres == refreshed.genres)
        #expect(stored.ratings.first?.comment == "Bewertung gehört weiterhin zu Arrival")
        #expect(movies.movies.first(where: { $0.id == otherMovie.id })?.ratings.isEmpty == true)
        let pendingMutation = try fixture.mutation(movies)
        #expect(pendingMutation.key.movieId == fixture.movie.id)
        #expect(!session.shouldDismiss)
    }

    @Test func remoteRemovalDisablesSavingWithoutRecreatingTheMovieOrDiscardingItsDraft() async throws {
        let fixture = try MovieRatingIntegrationFixture()
        defer { fixture.cleanup() }
        let movies = fixture.makeStore()
        let users = fixture.makeFlowUsers()
        let drafts = fixture.makeFlowDraftStore()
        let session = fixture.makeFlowSession(movieStore: movies, draftStore: drafts)
        await session.activate(movieStore: movies, userStore: users)
        let key = try #require(session.editor.context?.key)
        let rawComment = "  Bleibt auch nach Entfernen des Films.\n\nUnverändert.  "
        session.editor.editComment(rawComment)
        fixture.defaults.set(true, forKey: GroupScopedStorage.UserDefaultsKey.movieStoreSyncMeta(
            groupId: nil, suffix: "hasCloudBaseline"
        ))
        fixture.loader.movieSnapshot = MovieStoreCloudMovieSnapshot(
            entries: [], deletedMovieIDs: [], isFullSnapshot: true
        )

        await movies.loadFromCloud()
        session.refresh(movieStore: movies, userStore: users)
        let result = await session.save(movieStore: movies, userStore: users)
        let didClose = await session.close()

        #expect(didClose)
        #expect(result == .notAllowed(message: MovieRatingEligibility.unavailable.feedbackText))
        #expect(session.feedbackText == MovieRatingEligibility.unavailable.feedbackText)
        #expect(session.movie(in: movies) == nil)
        #expect(!session.editor.canEdit)
        #expect(session.editor.content.comment == rawComment)
        #expect(session.editor.hasDraft)
        #expect(!session.shouldDismiss)
        #expect(movies.movies.isEmpty)
        #expect(movies.pendingRatingChangesCount == 0)
        #expect(fixture.cloud.sent.isEmpty)
        #expect(fixture.loader.uploadedMovies.isEmpty)
        let reopened = fixture.makeFlowDraftStore()
        let retained = try await reopened.load(key: key)
        #expect(retained?.content.comment == rawComment)
        #expect(fixture.makeStore().movies.isEmpty)
    }

    @Test func movingTheFilmToBacklogLocksTheSameEditorAndRetainsItsDraft() async throws {
        let fixture = try MovieRatingIntegrationFixture()
        defer { fixture.cleanup() }
        let movies = fixture.makeStore()
        let users = fixture.makeFlowUsers()
        let drafts = fixture.makeFlowDraftStore()
        let session = fixture.makeFlowSession(movieStore: movies, draftStore: drafts)
        await session.activate(movieStore: movies, userStore: users)
        let key = try #require(session.editor.context?.key)
        session.editor.editComment("Entwurf vor dem Verschieben")
        movies.backlogMovies = movies.movies
        movies.movies = []

        session.refresh(movieStore: movies, userStore: users)
        let result = await session.save(movieStore: movies, userStore: users)
        let didClose = await session.close()

        #expect(didClose)
        #expect(session.movie(in: movies)?.id == fixture.movie.id)
        #expect(session.editor.isBacklog)
        #expect(!session.editor.canSubmit)
        #expect(result == .notAllowed(message: MovieRatingEligibility.lockedUntilWatched.feedbackText))
        #expect(session.feedbackText == MovieRatingEligibility.lockedUntilWatched.feedbackText)
        #expect(drafts.latestDraft(key: key)?.content.comment == "Entwurf vor dem Verschieben")
        #expect(movies.backlogMovies.first?.ratings.isEmpty == true)
        #expect(movies.pendingRatingChangesCount == 0)
    }

    @Test func directActivationAndSavingDoNotRunTheDetailLifecycle() async throws {
        let fixture = try MovieRatingIntegrationFixture(groupId: "direct-flow-\(UUID().uuidString)")
        defer { fixture.cleanup() }
        var seeded = fixture.movie
        seeded.tmdbId = 329865
        seeded.watchedDate = nil
        seeded.genres = nil
        seeded.cast = nil
        try fixture.persistence.saveMoviesImmediately([seeded], groupId: fixture.defaults.string(
            forKey: GroupScopedStorage.UserDefaultsKey.currentGroupId
        ))
        let movies = fixture.makeStore(useCloud: false)
        let users = fixture.makeFlowUsers()
        let drafts = fixture.makeFlowDraftStore()
        let groupId = movies.currentGroupId
        let previousDetailCount = OnboardingProgress.getDetailOpenCount(forGroupId: groupId)
        let session = fixture.makeFlowSession(movieStore: movies, draftStore: drafts)

        await session.activate(movieStore: movies, userStore: users)
        session.editor.editFazit(8)
        let result = await session.save(movieStore: movies, userStore: users)

        #expect(result == .saved)
        #expect(movies.movies.first?.watchedDate == nil)
        #expect(movies.movies.first?.genres == nil)
        #expect(movies.movies.first?.cast == nil)
        #expect(OnboardingProgress.getDetailOpenCount(forGroupId: groupId) == previousDetailCount)
        #expect(fixture.loader.requestedGroups.isEmpty)
        let persisted = try fixture.persistence.loadMoviesStrict(groupId: groupId)
        #expect(persisted.first?.watchedDate == nil)
    }
}
