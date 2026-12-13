import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct AcceptanceCompletionVariantsTests {
    @Test func aRealPlannedEveningCanFinishWithoutTouchingEitherMovieFile() async throws {
        let f = try AcceptanceJourneyFixture()
        let event = try await f.makePlannedEvent()
        f.clock.now = event.proposedStart.addingTimeInterval(7_200)
        let watchedURL = f.persistence.fileURLForTesting(kind: .watchedMovies, groupId: f.group)
        let backlogURL = f.persistence.fileURLForTesting(kind: .backlogMovies, groupId: f.group)
        let watchedBytes = try Data(contentsOf: watchedURL)
        let backlogBytes = try Data(contentsOf: backlogURL)
        let request = try f.request(event: event, withoutMovie: true)
        let result = await f.coordinator.complete(request)

        #expect(result.status == .locallyComplete)
        #expect(result.operationID == request.intent.id)
        #expect(result.movieID == nil)
        #expect(try Data(contentsOf: watchedURL) == watchedBytes)
        #expect(try Data(contentsOf: backlogURL) == backlogBytes)
        #expect(try f.movies.ratingJournal.entries(groupId: f.group).isEmpty)
        let snapshot = try await f.local.loadConfirmed()
        let completed = try #require(snapshot.eventsByGroup[f.group]?.first { $0.id == event.id })
        #expect(completed.completion == request.intent.completion)
        #expect(completed.completion?.actualMovie == nil)

        await f.restart()
        let loaded = try #require(f.nights.events(for: f.group).first { $0.id == event.id })
        let retry = try f.request(event: loaded, withoutMovie: true)
        #expect(retry.intent.id == request.intent.id)
        #expect(await f.coordinator.complete(retry) == result)
        #expect(f.nights.events(for: f.group).map(\.id) == [event.id])
        #expect(try Data(contentsOf: watchedURL) == watchedBytes)
        #expect(try Data(contentsOf: backlogURL) == backlogBytes)
        let draftKey = RatingDraftKey(groupId: f.group, movieId: f.backlog.id, reviewerId: f.member.id)
        #expect(try await RatingDraftStore(rootURL: f.resources.rootURL).load(key: draftKey) == nil)
        await f.cleanup()
    }

    @Test func linkingAnAlreadyWatchedMoviePreservesItsUnknownDateAcrossRestart() async throws {
        let f = try AcceptanceJourneyFixture()
        let event = try await f.makePlannedEvent()
        f.clock.now = event.proposedStart.addingTimeInterval(7_200)
        let contribution = Rating(reviewerId: f.member.id, reviewerName: f.member.name,
            scores: [:], comment: "Historischer vollständiger Textbeitrag")
        let saved = await f.movies.upsertRating(for: f.watched.id, rating: contribution,
            context: f.movies.ratingWriteContext)
        #expect(saved == .saved)
        let historical = try #require(f.movies.movies.first { $0.id == f.watched.id })
        #expect(historical.watchedDate == nil)
        #expect(historical.ratings.count == 1)
        #expect(historical.ratings.first?.id == contribution.id)
        #expect(historical.ratings.first?.comment == contribution.comment)
        // Linking checkpoints both caches. A fresh JSON encoding may reorder
        // object keys, so compare every persisted movie and rating in list order.
        let watchedBefore = try f.persistence.loadMoviesStrict(groupId: f.group)
        #expect(watchedBefore == [historical])
        let backlogBefore = try f.persistence.loadBacklogMoviesStrict(groupId: f.group)
        let request = try f.request(event: event, movieID: historical.id)
        #expect(request.intent.moviePlan.kind == .link)
        let result = await f.coordinator.complete(request)

        #expect(result.status == .locallyComplete)
        #expect(request.intent.completion.watchedDate == event.proposedStart)
        #expect(request.intent.completion.actualMovie?.movieId == historical.id)
        let watchedAfter = try f.persistence.loadMoviesStrict(groupId: f.group)
        #expect(watchedAfter.first { $0.id == historical.id } == historical)
        #expect(watchedAfter == watchedBefore)
        #expect(try f.persistence.loadBacklogMoviesStrict(groupId: f.group) == backlogBefore)
        #expect(try f.movies.movieDirtyJournal.entriesStrict(groupId: f.group).isEmpty)

        await f.restart()
        let watchedReloaded = try f.persistence.loadMoviesStrict(groupId: f.group)
        #expect(watchedReloaded == watchedBefore)
        #expect(f.movies.movies == watchedBefore)
        #expect(f.movies.movies.first { $0.id == historical.id } == historical)
        #expect(f.movies.movies.first { $0.id == historical.id }?.watchedDate == nil)
        #expect(f.movies.movies.first { $0.id == historical.id }?.ratings.first?.averageStars == nil)
        let snapshot = try await f.local.loadConfirmed()
        #expect(snapshot.eventsByGroup[f.group]?.first { $0.id == event.id }?.completion == request.intent.completion)
        #expect(f.movies.backlogMovies == backlogBefore)
        #expect(f.users.selectedUser?.id == f.member.id)
        #expect(f.movies.ratingWriteContext.groupId == f.group)
        await f.cleanup()
    }
}
