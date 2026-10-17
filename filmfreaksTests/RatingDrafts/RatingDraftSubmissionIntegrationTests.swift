import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct RatingDraftSubmissionIntegrationTests {
    @Test func acceptedOfflineSaveRemovesTheDraftAndRestoresTheSubmittedRatingAfterRestart() async throws {
        let fixture = try MovieRatingIntegrationFixture()
        defer { fixture.cleanup() }
        let movies = fixture.makeStore()
        let drafts = makeDraftStore(fixture)
        let editor = RatingDraftEditor(store: drafts, timing: fixture.clock)
        let context = makeContext(fixture, movies: movies)
        await editor.activate(context: context, submittedRating: nil, isAvailable: true, isBacklog: false)
        let rawComment = "  Erster Absatz.\n\nZweiter Absatz.  \n"
        editor.editScores([.action: 3, .suspense: 2, .emotion: 1, .humor: 3, .music: 2, .ambition: 1, .erotic: 0])
        editor.editFazit(9)
        editor.editComment(rawComment)
        await editor.flush()
        let token = try #require(editor.beginSubmission())

        let result = await movies.upsertRating(
            for: token.key.movieId, rating: token.submittedRating, context: token.context.writeContext
        )
        let accepted = try #require(movies.movies.first?.ratings.first)
        let showFeedback = await editor.completeSubmission(token, result: result, submittedRating: accepted)

        #expect(result == .savedPendingSync)
        #expect(showFeedback)
        #expect(!editor.hasDraft)
        #expect(!editor.hasPendingChanges)
        #expect(movies.pendingRatingChangesCount == 1)
        #expect(fixture.cloud.sent.isEmpty)
        #expect(accepted.comment == "Erster Absatz.\n\nZweiter Absatz.")
        #expect(accepted.scores.count == RatingCriterion.allCases.count)
        #expect(accepted.fazitScore == 9)
        let reopenedDraftStore = makeDraftStore(fixture)
        let restoredDraft = try await reopenedDraftStore.load(key: context.key)
        #expect(restoredDraft == nil)
        movies.ratingSyncCoordinator?.cancelScheduledFlush()
        let restartedMovies = fixture.makeStore()
        #expect(restartedMovies.movies.first?.ratings == [accepted])
        #expect(restartedMovies.pendingRatingChangesCount == 1)
    }

    @Test func failedLocalRatingAdmissionPreservesTheRawDraftAcrossRestart() async throws {
        let fixture = try MovieRatingIntegrationFixture()
        defer { fixture.cleanup() }
        let movies = fixture.makeStore()
        let drafts = makeDraftStore(fixture)
        let editor = RatingDraftEditor(store: drafts, timing: fixture.clock)
        let context = makeContext(fixture, movies: movies)
        await editor.activate(context: context, submittedRating: nil, isAvailable: true, isBacklog: false)
        let rawComment = "  Dieser Absatz bleibt.\n\nAuch ohne lokale Annahme.  "
        editor.editComment(rawComment)
        await editor.flush()
        let token = try #require(editor.beginSubmission())
        fixture.fileAccess.failWrites = true

        let result = await movies.upsertRating(
            for: token.key.movieId, rating: token.submittedRating, context: token.context.writeContext
        )
        _ = await editor.completeSubmission(token, result: result, submittedRating: nil)

        if case .localFailure = result {} else { Issue.record("The simulated cache failure must reject local admission.") }
        #expect(editor.hasDraft)
        #expect(editor.hasPendingChanges)
        #expect(editor.content.comment == rawComment)
        #expect(editor.errorMessage != nil)
        #expect(movies.movies.first?.ratings.isEmpty == true)
        #expect(movies.pendingRatingChangesCount == 0)
        #expect(fixture.cloud.sent.isEmpty)
        let restartedDrafts = makeDraftStore(fixture)
        let restored = try await restartedDrafts.load(key: context.key)
        #expect(restored?.content.comment == rawComment)
        #expect(restored?.revision == token.revision)
    }

    @Test func typingDuringSaveKeepsTheNewRevisionAndRebasesItOnTheAcceptedRating() async throws {
        let fixture = try MovieRatingIntegrationFixture()
        defer { fixture.cleanup() }
        let movies = fixture.makeStore()
        let drafts = makeDraftStore(fixture)
        let editor = RatingDraftEditor(store: drafts, timing: fixture.clock)
        let context = makeContext(fixture, movies: movies)
        await editor.activate(context: context, submittedRating: nil, isAvailable: true, isBacklog: false)
        editor.editComment("Erste ausdrücklich gespeicherte Fassung")
        let token = try #require(editor.beginSubmission())
        let result = await movies.upsertRating(
            for: token.key.movieId, rating: token.submittedRating, context: token.context.writeContext
        )
        let accepted = try #require(movies.movies.first?.ratings.first)
        // The local store has accepted the first snapshot, but its caller has not
        // delivered the completion to the editor yet.
        let newerComment = "Erste Fassung\n\n  und ein noch nicht gespeicherter Zusatz  "
        editor.editComment(newerComment)
        editor.editFazit(8)
        await editor.flush()

        let showOldFeedback = await editor.completeSubmission(token, result: result, submittedRating: accepted)
        await editor.flush()

        #expect(!showOldFeedback)
        #expect(editor.hasPendingChanges)
        #expect(editor.hasDraft)
        #expect(!editor.needsConflictChoice)
        #expect(editor.content.comment == newerComment)
        #expect(movies.movies.first?.ratings.first?.comment == "Erste ausdrücklich gespeicherte Fassung")
        let restartedDrafts = makeDraftStore(fixture)
        let loadedDraft = try await restartedDrafts.load(key: context.key)
        let restored = try #require(loadedDraft)
        #expect(restored.revision != token.revision)
        #expect(restored.content.comment == newerComment)
        #expect(restored.content.fazitScore == 8)
        #expect(restored.baseline == accepted)
        let reopenedEditor = RatingDraftEditor(store: restartedDrafts, timing: fixture.clock)
        await reopenedEditor.activate(context: context, submittedRating: accepted, isAvailable: true, isBacklog: false)
        #expect(!reopenedEditor.needsConflictChoice)
        #expect(reopenedEditor.hasPendingChanges)
    }

    @Test func completionAfterGroupSwitchCleansOnlyTheCapturedGroupDraft() async throws {
        let fixture = try MovieRatingIntegrationFixture()
        defer { fixture.cleanup() }
        let movies = fixture.makeStore()
        let drafts = makeDraftStore(fixture)
        let editor = RatingDraftEditor(store: drafts, timing: fixture.clock)
        let firstContext = makeContext(fixture, movies: movies)
        await editor.activate(context: firstContext, submittedRating: nil, isAvailable: true, isBacklog: false)
        editor.editComment("Standardgruppe")
        let token = try #require(editor.beginSubmission())
        let result = await movies.upsertRating(
            for: token.key.movieId, rating: token.submittedRating, context: token.context.writeContext
        )
        let accepted = try #require(movies.movies.first?.ratings.first)
        try fixture.persistence.saveMoviesImmediately([fixture.movie], groupId: "other-group")
        try fixture.persistence.saveBacklogMoviesImmediately([], groupId: "other-group")
        movies.joinGroup(withInviteCode: "other-group")
        let secondContext = makeContext(fixture, movies: movies)
        await editor.activate(context: secondContext, submittedRating: nil, isAvailable: true, isBacklog: false)
        editor.editComment("Ungespeicherter Text in der anderen Gruppe")
        await editor.flush()

        let showOldFeedback = await editor.completeSubmission(token, result: result, submittedRating: accepted)

        #expect(!showOldFeedback)
        #expect(editor.context == secondContext)
        #expect(editor.hasPendingChanges)
        #expect(editor.content.comment == "Ungespeicherter Text in der anderen Gruppe")
        let restartedDrafts = makeDraftStore(fixture)
        let firstDraft = try await restartedDrafts.load(key: firstContext.key)
        let secondDraft = try await restartedDrafts.load(key: secondContext.key)
        #expect(firstDraft == nil)
        #expect(secondDraft?.content.comment == "Ungespeicherter Text in der anderen Gruppe")
        #expect(movies.movies.first?.ratings.isEmpty == true)
        #expect(fixture.cloud.sent.isEmpty)
    }

    @Test func localOnlyExplicitSaveAlsoRemovesTheDraftWithoutCreatingCloudWork() async throws {
        let fixture = try MovieRatingIntegrationFixture()
        defer { fixture.cleanup() }
        let movies = fixture.makeStore(useCloud: false)
        let drafts = makeDraftStore(fixture)
        let editor = RatingDraftEditor(store: drafts, timing: fixture.clock)
        let context = makeContext(fixture, movies: movies)
        await editor.activate(context: context, submittedRating: nil, isAvailable: true, isBacklog: false)
        editor.editFazit(7)
        let token = try #require(editor.beginSubmission())

        let result = await movies.upsertRating(
            for: token.key.movieId, rating: token.submittedRating, context: token.context.writeContext
        )
        let accepted = try #require(movies.movies.first?.ratings.first)
        _ = await editor.completeSubmission(token, result: result, submittedRating: accepted)

        #expect(result == .saved)
        #expect(!editor.hasPendingChanges)
        #expect(drafts.latestDraft(key: context.key) == nil)
        #expect(movies.pendingCloudChangesCount == 0)
        #expect(fixture.cloud.sent.isEmpty)
        let restartedMovies = fixture.makeStore(useCloud: false)
        #expect(restartedMovies.movies.first?.ratings == [accepted])
    }

    private func makeDraftStore(_ fixture: MovieRatingIntegrationFixture) -> RatingDraftStore {
        RatingDraftStore(rootURL: fixture.rootURL, timing: fixture.clock, debounce: 600)
    }

    private func makeContext(_ fixture: MovieRatingIntegrationFixture, movies: MovieStore) -> RatingDraftEditorContext {
        RatingDraftEditorContext(
            key: RatingDraftKey(groupId: movies.currentGroupId, movieId: fixture.movie.id, reviewerId: fixture.reviewerID),
            writeContext: movies.ratingWriteContext,
            reviewerName: "Marc"
        )
    }
}
