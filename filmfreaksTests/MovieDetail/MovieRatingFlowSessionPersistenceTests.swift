import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieRatingFlowSessionPersistenceTests {
    @Test func offlineAcceptanceCleansTheDraftAndKeepsFeedbackAfterTheUnratedRowDisappears() async throws {
        let fixture = try MovieRatingIntegrationFixture()
        defer { fixture.cleanup() }
        let movies = fixture.makeStore()
        let users = fixture.makeFlowUsers()
        let drafts = fixture.makeFlowDraftStore()
        let session = fixture.makeFlowSession(movieStore: movies, draftStore: drafts)
        await session.activate(movieStore: movies, userStore: users)
        let key = try #require(session.editor.context?.key)
        let unratedBeforeSave = movies.movies.filter { $0.ratings.isEmpty }
        #expect(unratedBeforeSave.map(\.id).contains(fixture.movie.id))
        session.editor.editScores([.action: 3, .emotion: 2])
        session.editor.editFazit(9)
        session.editor.editComment("  Ein vollständiger Absatz.\n\nNoch ein Absatz mit allen Details.  ")
        let didCheckpoint = await session.close()

        let result = await session.save(movieStore: movies, userStore: users)

        #expect(didCheckpoint)
        #expect(result == .savedPendingSync)
        #expect(session.feedbackText == MovieRatingSaveResult.savedPendingSync.feedbackText)
        #expect(!session.shouldDismiss)
        #expect(session.isCurrent(movieStore: movies, userStore: users))
        #expect(session.movie(in: movies)?.id == fixture.movie.id)
        let unratedAfterSave = movies.movies.filter { $0.ratings.isEmpty }
        #expect(unratedAfterSave.isEmpty)
        #expect(!session.editor.hasDraft)
        #expect(!session.editor.hasPendingChanges)
        #expect(drafts.latestDraft(key: key) == nil)
        #expect(movies.pendingRatingChangesCount == 1)
        #expect(fixture.cloud.sent.isEmpty)
        let accepted = try #require(movies.movies.first?.ratings.first)
        #expect(accepted.reviewerId == fixture.reviewerID)
        #expect(accepted.comment == "Ein vollständiger Absatz.\n\nNoch ein Absatz mit allen Details.")
        #expect(accepted.fazitScore == 9)
        let reopenedDrafts = fixture.makeFlowDraftStore()
        let remaining = try await reopenedDrafts.load(key: key)
        #expect(remaining == nil)
        let restartedMovies = fixture.makeStore()
        #expect(restartedMovies.movies.first?.ratings == [accepted])
        #expect(restartedMovies.pendingRatingChangesCount == 1)
    }

    @Test func localAdmissionFailureShowsFeedbackAndRetainsTheExactDraftForReopening() async throws {
        let fixture = try MovieRatingIntegrationFixture()
        defer { fixture.cleanup() }
        let movies = fixture.makeStore()
        let users = fixture.makeFlowUsers()
        let drafts = fixture.makeFlowDraftStore()
        let session = fixture.makeFlowSession(movieStore: movies, draftStore: drafts)
        await session.activate(movieStore: movies, userStore: users)
        let key = try #require(session.editor.context?.key)
        let rawComment = "  Lokal noch nicht abgegeben.\n\n  Mit unveränderten Leerzeichen.  "
        session.editor.editComment(rawComment)
        session.editor.editFazit(7)
        let didCheckpoint = await session.close()
        let revision = try #require(drafts.latestDraft(key: key)?.revision)
        fixture.fileAccess.failWrites = true

        let optionalResult = await session.save(movieStore: movies, userStore: users)
        let result = try #require(optionalResult)

        #expect(didCheckpoint)
        if case .localFailure = result {} else { Issue.record("The local checkpoint failure must reject admission.") }
        #expect(session.feedbackText == result.feedbackText)
        #expect(session.editor.errorMessage != nil)
        #expect(session.editor.hasDraft)
        #expect(session.editor.hasPendingChanges)
        #expect(session.editor.content.comment == rawComment)
        #expect(drafts.latestDraft(key: key)?.revision == revision)
        #expect(movies.movies.first?.ratings.isEmpty == true)
        #expect(movies.pendingRatingChangesCount == 0)
        #expect(fixture.cloud.sent.isEmpty)
        let reopened = fixture.makeFlowSession(movieStore: movies, draftStore: fixture.makeFlowDraftStore())
        await reopened.activate(movieStore: movies, userStore: users)
        #expect(reopened.editor.content.comment == rawComment)
        #expect(reopened.editor.content.fazitScore == 7)
        #expect(reopened.editor.canSubmit)
        #expect(reopened.feedbackText == nil)
    }

    @Test func aDirectReopeningContinuesTheRawDraftWithoutPublishingARating() async throws {
        let fixture = try MovieRatingIntegrationFixture()
        defer { fixture.cleanup() }
        let movies = fixture.makeStore()
        let users = fixture.makeFlowUsers()
        let first = fixture.makeFlowSession(movieStore: movies, draftStore: fixture.makeFlowDraftStore())
        await first.activate(movieStore: movies, userStore: users)
        let rawComment = "  Angefangene Rezension.\n\nDer nächste Absatz folgt.  "
        first.editor.editScores([.humor: 1, .music: 3])
        first.editor.editComment(rawComment)
        first.editor.editFazit(8)
        let didCheckpoint = await first.close()
        let reopened = fixture.makeFlowSession(
            movieStore: movies, draftStore: fixture.makeFlowDraftStore(), entry: .groupRatings
        )

        await reopened.activate(movieStore: movies, userStore: users)

        #expect(didCheckpoint)
        #expect(reopened.editor !== first.editor)
        #expect(reopened.editor.content.comment == rawComment)
        #expect(reopened.editor.content.scores[.humor] == 1)
        #expect(reopened.editor.content.scores[.music] == 3)
        #expect(reopened.editor.content.fazitScore == 8)
        #expect(reopened.editor.hasDraft)
        #expect(reopened.editor.canSubmit)
        #expect(!reopened.editor.needsConflictChoice)
        #expect(movies.movies.first?.ratings.isEmpty == true)
        #expect(movies.pendingRatingChangesCount == 0)
        #expect(fixture.cloud.sent.isEmpty)
    }

    @Test func refreshedBaselineRequiresAnExplicitConflictChoiceInTheDirectFlow() async throws {
        let fixture = try MovieRatingIntegrationFixture()
        defer { fixture.cleanup() }
        let baseline = fixture.rating("Ursprüngliche abgegebene Rezension")
        var seeded = fixture.movie
        seeded.ratings = [baseline]
        try fixture.persistence.saveMoviesImmediately([seeded], groupId: nil)
        let movies = fixture.makeStore()
        let users = fixture.makeFlowUsers()
        let session = fixture.makeFlowSession(movieStore: movies, draftStore: fixture.makeFlowDraftStore())
        await session.activate(movieStore: movies, userStore: users)
        session.editor.editComment("Mein nicht abgegebener Entwurf\n\nMit eigenem zweiten Absatz")
        var remote = baseline
        remote.comment = "Anderswo ausdrücklich gespeicherte Rezension"
        fixture.loader.ratingSnapshot = MovieStoreCloudRatingSnapshot(
            ratingsByMovieId: [fixture.movie.id: [remote]], deletedKeys: [], isFullSnapshot: true
        )

        await movies.loadFromCloud()
        session.refresh(movieStore: movies, userStore: users)
        let blocked = await session.save(movieStore: movies, userStore: users)

        #expect(blocked == nil)
        #expect(session.editor.needsConflictChoice)
        #expect(!session.editor.canEdit)
        #expect(session.editor.content.comment == "Mein nicht abgegebener Entwurf\n\nMit eigenem zweiten Absatz")
        #expect(movies.movies.first?.ratings.first?.comment == remote.comment)
        #expect(movies.pendingRatingChangesCount == 0)

        session.editor.continueDraft()
        let accepted = await session.save(movieStore: movies, userStore: users)

        #expect(accepted == .savedPendingSync)
        #expect(!session.editor.needsConflictChoice)
        #expect(!session.editor.hasDraft)
        #expect(session.feedbackText == MovieRatingSaveResult.savedPendingSync.feedbackText)
        #expect(movies.movies.first?.ratings.first?.comment == "Mein nicht abgegebener Entwurf\n\nMit eigenem zweiten Absatz")
    }
}
