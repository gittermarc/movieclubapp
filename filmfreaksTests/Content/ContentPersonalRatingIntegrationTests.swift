import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct ContentPersonalRatingIntegrationTests {
    @Test func offlineAcceptedContributionDisappearsFromMissingWhileItsFlowStaysOpenAndDeleteReaddsIt() async throws {
        let fixture = try MovieRatingIntegrationFixture()
        defer { fixture.cleanup() }
        let movies = fixture.makeStore()
        let users = fixture.makeFlowUsers()
        let session = fixture.makeFlowSession(movieStore: movies, draftStore: fixture.makeFlowDraftStore())
        await session.activate(movieStore: movies, userStore: users)
        #expect(snapshot(movies: movies, users: users).watchedItems.map(\.movieId) == [fixture.movie.id])
        session.editor.editComment("Ein ausdrücklich abgegebener reiner Textbeitrag.")
        #expect(snapshot(movies: movies, users: users).watchedItems.map(\.movieId) == [fixture.movie.id])

        let saved = await session.save(movieStore: movies, userStore: users)

        #expect(saved == .savedPendingSync)
        #expect(snapshot(movies: movies, users: users).watchedItems.isEmpty)
        #expect(try ownStatus(movies: movies, users: users) == .submitted)
        #expect(movies.pendingRatingChangesCount == 1)
        #expect(fixture.cloud.sent.isEmpty)
        #expect(session.movie(in: movies)?.id == fixture.movie.id)
        #expect(session.isCurrent(movieStore: movies, userStore: users))
        #expect(!session.shouldDismiss)
        #expect(session.feedbackText == MovieRatingSaveResult.savedPendingSync.feedbackText)
        #expect(!session.editor.hasPendingChanges)

        fixture.fileAccess.failWrites = true
        let rejectedDelete = await movies.deleteRating(for: fixture.movie.id, reviewerId: fixture.reviewerID)
        #expect(!rejectedDelete.isLocallyAccepted)
        #expect(try ownStatus(movies: movies, users: users) == .submitted)
        #expect(snapshot(movies: movies, users: users).watchedItems.isEmpty)
        fixture.fileAccess.failWrites = false
        let deleted = await movies.deleteRating(for: fixture.movie.id, reviewerId: fixture.reviewerID)

        #expect(deleted.isLocallyAccepted)
        #expect(snapshot(movies: movies, users: users).watchedItems.map(\.movieId) == [fixture.movie.id])
        #expect(try ownStatus(movies: movies, users: users) == .missing)
        #expect(fixture.cloud.sent.isEmpty)
    }

    @Test(arguments: [false, true])
    func draftAndLocalSaveFailureNeverChangeWhetherAContributionWasSubmitted(alreadySubmitted: Bool) async throws {
        let fixture = try MovieRatingIntegrationFixture()
        defer { fixture.cleanup() }
        if alreadySubmitted {
            var seeded = fixture.movie
            seeded.ratings = [fixture.rating("Zuvor ausdrücklich abgegeben")]
            try fixture.persistence.saveMoviesImmediately([seeded], groupId: nil)
        }
        let movies = fixture.makeStore()
        let users = fixture.makeFlowUsers()
        let drafts = fixture.makeFlowDraftStore()
        let session = fixture.makeFlowSession(movieStore: movies, draftStore: drafts)
        await session.activate(movieStore: movies, userStore: users)
        let expected: ContentOwnRatingStatus = alreadySubmitted ? .submitted : .missing
        let expectedIDs = alreadySubmitted ? [] : [fixture.movie.id]
        #expect(try ownStatus(movies: movies, users: users) == expected)
        session.editor.editComment("Mein noch nicht abgegebener Entwurf")
        let didFlush = await session.close()
        #expect(didFlush)
        #expect(session.editor.hasDraft)
        #expect(try ownStatus(movies: movies, users: users) == expected)
        #expect(snapshot(movies: movies, users: users).watchedItems.map(\.movieId) == expectedIDs)
        fixture.fileAccess.failWrites = true

        let result = await session.save(movieStore: movies, userStore: users)
        let saved = try #require(result)

        if case .localFailure = saved {} else { Issue.record("The injected local failure must reject submission.") }
        #expect(!saved.isLocallyAccepted)
        #expect(try ownStatus(movies: movies, users: users) == expected)
        #expect(snapshot(movies: movies, users: users).watchedItems.map(\.movieId) == expectedIDs)
        #expect(session.editor.hasDraft)
        #expect(session.editor.content.comment == "Mein noch nicht abgegebener Entwurf")
        #expect(session.feedbackText == saved.feedbackText)
        #expect(!session.shouldDismiss)
        #expect(movies.pendingRatingChangesCount == 0)
        #expect(fixture.cloud.sent.isEmpty)
    }

    private func personalContext(movies: MovieStore, users: UserStore) -> ContentPersonalRatingContext {
        ContentPersonalRatingContext(
            groupId: movies.ratingWriteContext.groupId, userGroupId: users.currentGroupId,
            selectedUser: users.selectedUser, members: users.users, writeContext: movies.ratingWriteContext
        )
    }

    private func snapshot(movies: MovieStore, users: UserStore) -> ContentMovieItemsSnapshot {
        ContentMovieItemsSnapshotBuilder.build(
            input: .init(
                watchedMovies: movies.movies, backlogMovies: movies.backlogMovies,
                watchedSearchText: "", backlogSearchText: "", filterByUser: nil,
                sort: .titleAZ, ratingDisplayMode: .ratingAverage, showTMDbRatingsInLists: false,
                personalContext: personalContext(movies: movies, users: users), personalFilter: .missingOwnRating
            ), searchIndex: MovieSearchIndexCache()
        )
    }

    private func ownStatus(movies: MovieStore, users: UserStore) throws -> ContentOwnRatingStatus {
        let movie = try #require(movies.movies.first)
        return personalContext(movies: movies, users: users).status(in: movie)
    }
}
