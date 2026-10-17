import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct RatingDraftIsolationIntegrationTests {
    @Test func editingAndCheckpointingADraftNeverChangesSubmittedRatingsOrDerivedSnapshots() async throws {
        let submitted = Rating(
            reviewerId: UUID(), reviewerName: "Bereits bewertet", scores: [.action: 3],
            comment: "Abgegebene Rezension", fazitScore: 8,
            updatedAt: Date(timeIntervalSince1970: 1_799_000_000)
        )
        let fixture = try MovieRatingIntegrationFixture(ratings: [submitted])
        defer { fixture.cleanup() }
        var movie = fixture.movie
        movie.watchedDate = Date(timeIntervalSince1970: 1_799_000_000)
        movie.tmdbId = 329_865
        try fixture.persistence.saveMoviesImmediately([movie], groupId: nil)
        let movies = fixture.makeStore()
        let initialMovies = movies.movies
        let beforeStats = stats(movies.movies)
        let beforeActivities = activities(movies.movies)
        let beforeSeeds = MovieDiscoverySeedBuilder.seedMovies(from: movies.movies)
        let drafts = RatingDraftStore(rootURL: fixture.rootURL, timing: fixture.clock, debounce: 600)
        let editor = RatingDraftEditor(store: drafts, timing: fixture.clock)
        let context = makeContext(
            movies: movies, movieID: movie.id, reviewerID: fixture.reviewerID, reviewerName: "Noch nicht abgegeben"
        )
        await editor.activate(context: context, submittedRating: nil, isAvailable: true, isBacklog: false)

        editor.editScores([.action: 1, .emotion: 1, .music: 1])
        editor.editFazit(1)
        editor.editComment("Dieser Entwurf ist noch keine Rezension.\n\nEr bleibt privat.")
        await editor.flush()

        let afterStats = stats(movies.movies)
        let afterActivities = activities(movies.movies)
        let afterSeeds = MovieDiscoverySeedBuilder.seedMovies(from: movies.movies)
        #expect(editor.hasDraft)
        #expect(movies.movies == initialMovies)
        #expect(movies.movies.first?.averageRating == 10)
        #expect(movies.movies.first?.averageFazit == 8)
        #expect(afterStats.totalRatingsCount == beforeStats.totalRatingsCount)
        #expect(afterStats.numericRatingsCount == beforeStats.numericRatingsCount)
        #expect(afterStats.overallAverageRating == beforeStats.overallAverageRating)
        #expect(afterStats.activeReviewerKeysSet == beforeStats.activeReviewerKeysSet)
        #expect(afterActivities.allItems == beforeActivities.allItems)
        #expect(afterSeeds == beforeSeeds)
        #expect(movies.pendingRatingChangesCount == 0)
        #expect(movies.pendingCloudChangesCount == 0)
        #expect(fixture.cloud.sent.isEmpty)
        let journal = try fixture.journal.entries(groupId: nil)
        #expect(journal.isEmpty)
        let cached = try fixture.persistence.loadMoviesStrict(groupId: nil)
        #expect(cached == initialMovies)
    }

    @Test func aRemovedMovieKeepsItsDraftButCannotBeResurrectedBySubmissionOrRestart() async throws {
        let fixture = try MovieRatingIntegrationFixture()
        defer { fixture.cleanup() }
        let movies = fixture.makeStore()
        let drafts = RatingDraftStore(rootURL: fixture.rootURL, timing: fixture.clock, debounce: 600)
        let editor = RatingDraftEditor(store: drafts, timing: fixture.clock)
        let context = makeContext(movies: movies, movieID: fixture.movie.id, reviewerID: fixture.reviewerID)
        await editor.activate(context: context, submittedRating: nil, isAvailable: true, isBacklog: false)
        editor.editComment("Unveröffentlichter Text zu einem inzwischen entfernten Film")
        await editor.flush()
        let token = try #require(editor.beginSubmission())
        movies.isApplyingCloudUpdate = true
        movies.movies = []
        movies.isApplyingCloudUpdate = false
        try fixture.persistence.saveMoviesImmediately([], groupId: nil)
        editor.refreshSubmittedRating(nil, isAvailable: false, isBacklog: false)

        let result = await movies.upsertRating(
            for: token.key.movieId, rating: token.submittedRating, context: token.context.writeContext
        )
        _ = await editor.completeSubmission(token, result: result, submittedRating: nil)

        if case .notAllowed = result {} else { Issue.record("An unavailable movie must reject rating submission.") }
        #expect(!editor.canEdit)
        #expect(!editor.canSubmit)
        #expect(editor.beginSubmission() == nil)
        #expect(editor.hasDraft)
        #expect(movies.movies.isEmpty)
        #expect(movies.pendingRatingChangesCount == 0)
        let restartedMovies = fixture.makeStore()
        let restartedDrafts = RatingDraftStore(rootURL: fixture.rootURL, timing: fixture.clock, debounce: 600)
        let restoredDraft = try await restartedDrafts.load(key: context.key)
        #expect(restoredDraft?.content.comment == token.content.comment)
        #expect(restartedMovies.movies.isEmpty)
        #expect(fixture.cloud.sent.isEmpty)
    }

    @Test func switchingFilmAndMemberCheckpointsTheOldKeyAndNameChangesKeepTheStableDraft() async throws {
        let fixture = try MovieRatingIntegrationFixture()
        defer { fixture.cleanup() }
        let otherMovie = Movie(title: "Heat", year: "1995")
        try fixture.persistence.saveMoviesImmediately([fixture.movie, otherMovie], groupId: nil)
        let movies = fixture.makeStore()
        let drafts = RatingDraftStore(rootURL: fixture.rootURL, timing: fixture.clock, debounce: 600)
        let editor = RatingDraftEditor(store: drafts, timing: fixture.clock)
        let first = makeContext(movies: movies, movieID: fixture.movie.id, reviewerID: fixture.reviewerID)
        await editor.activate(context: first, submittedRating: nil, isAvailable: true, isBacklog: false)
        editor.editComment("Erster Film – noch vor dem verzögerten Schreiben")
        let second = makeContext(movies: movies, movieID: otherMovie.id, reviewerID: fixture.reviewerID)
        await editor.activate(context: second, submittedRating: nil, isAvailable: true, isBacklog: false)
        #expect(!editor.hasDraft)
        editor.editComment("Zweiter Film")
        let otherMember = makeContext(movies: movies, movieID: fixture.movie.id, reviewerID: UUID(), reviewerName: "Michi")
        await editor.activate(context: otherMember, submittedRating: nil, isAvailable: true, isBacklog: false)
        #expect(!editor.hasDraft)
        editor.editComment("Anderes Mitglied")
        await editor.activate(context: nil, submittedRating: nil, isAvailable: true, isBacklog: false)
        editor.editComment("Ohne Profil darf nichts gespeichert werden")
        #expect(!editor.hasDraft)
        #expect(!editor.canEdit)

        let restartedMovies = fixture.makeStore()
        let restartedDrafts = RatingDraftStore(rootURL: fixture.rootURL, timing: fixture.clock, debounce: 600)
        let restartedEditor = RatingDraftEditor(store: restartedDrafts, timing: fixture.clock)
        let renamed = makeContext(
            movies: restartedMovies, movieID: fixture.movie.id,
            reviewerID: fixture.reviewerID, reviewerName: "Marc umbenannt"
        )
        await restartedEditor.activate(context: renamed, submittedRating: nil, isAvailable: true, isBacklog: false)
        #expect(restartedEditor.content.comment == "Erster Film – noch vor dem verzögerten Schreiben")
        #expect(restartedEditor.hasDraft)
        let secondDraft = try await restartedDrafts.load(key: second.key)
        let memberDraft = try await restartedDrafts.load(key: otherMember.key)
        #expect(secondDraft?.content.comment == "Zweiter Film")
        #expect(memberDraft?.content.comment == "Anderes Mitglied")
        #expect(restartedMovies.movies.allSatisfy { $0.ratings.isEmpty })
        #expect(fixture.cloud.sent.isEmpty)
    }

    @Test func aSubmissionStartedInAnOlderGroupActivationCannotRemoveEitherGroupsNewerInput() async throws {
        let fixture = try MovieRatingIntegrationFixture()
        defer { fixture.cleanup() }
        let movies = fixture.makeStore()
        let drafts = RatingDraftStore(rootURL: fixture.rootURL, timing: fixture.clock, debounce: 600)
        let editor = RatingDraftEditor(store: drafts, timing: fixture.clock)
        let first = makeContext(movies: movies, movieID: fixture.movie.id, reviewerID: fixture.reviewerID)
        await editor.activate(context: first, submittedRating: nil, isAvailable: true, isBacklog: false)
        editor.editComment("Alter Kontext")
        let token = try #require(editor.beginSubmission())
        try fixture.persistence.saveMoviesImmediately([fixture.movie], groupId: "other-group")
        try fixture.persistence.saveBacklogMoviesImmediately([], groupId: "other-group")
        movies.joinGroup(withInviteCode: "other-group")
        let other = makeContext(movies: movies, movieID: fixture.movie.id, reviewerID: fixture.reviewerID)
        await editor.activate(context: other, submittedRating: nil, isAvailable: true, isBacklog: false)
        editor.editComment("Neue Gruppe")

        let result = await movies.upsertRating(
            for: token.key.movieId, rating: token.submittedRating, context: token.context.writeContext
        )
        let showOldFeedback = await editor.completeSubmission(token, result: result, submittedRating: nil)
        await editor.flush()

        if case .notAllowed = result {} else { Issue.record("The captured old group must be rejected.") }
        #expect(!showOldFeedback)
        #expect(editor.content.comment == "Neue Gruppe")
        #expect(editor.hasPendingChanges)
        let restartedDrafts = RatingDraftStore(rootURL: fixture.rootURL, timing: fixture.clock, debounce: 600)
        let firstDraft = try await restartedDrafts.load(key: first.key)
        let otherDraft = try await restartedDrafts.load(key: other.key)
        #expect(firstDraft?.content.comment == "Alter Kontext")
        #expect(otherDraft?.content.comment == "Neue Gruppe")
        #expect(movies.movies.first?.ratings.isEmpty == true)
        #expect(fixture.cloud.sent.isEmpty)
    }

    private func makeContext(
        movies: MovieStore, movieID: UUID, reviewerID: UUID, reviewerName: String = "Marc"
    ) -> RatingDraftEditorContext {
        RatingDraftEditorContext(
            key: RatingDraftKey(groupId: movies.currentGroupId, movieId: movieID, reviewerId: reviewerID),
            writeContext: movies.ratingWriteContext, reviewerName: reviewerName
        )
    }

    private func stats(_ movies: [Movie]) -> StatsSnapshot {
        StatsSnapshotBuilder.computeSnapshot(
            movies: movies, users: [], ratingDisplayMode: .ratingAverage,
            selectedRange: .all, selectedLocationFilter: nil
        )
    }

    private func activities(_ movies: [Movie]) -> ContentActivityPreviewSnapshot {
        ContentActivityPreviewSnapshotBuilder.build(
            input: .init(
                watchedMovies: movies, backlogMovies: [], movieNightEvents: [],
                ratingDisplayMode: .ratingAverage, perSourceLimit: 20, totalLimit: 20
            )
        )
    }
}
