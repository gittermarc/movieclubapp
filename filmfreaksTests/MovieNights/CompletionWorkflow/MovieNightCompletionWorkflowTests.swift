import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightCompletionWorkflowTests {
    @Test func transfersTheSameMovieAndPreservesItsEntireOriginAndRatings() async throws {
        let f = try CompletionWorkflowFixture()
        try await f.seed()
        let request = try f.request()
        let result = await f.coordinator.complete(request)
        #expect(result.status == .locallyComplete)
        #expect(result.operationID == request.intent.id)
        var expected = f.backlog
        expected.watchedDate = request.intent.completion.watchedDate
        expected.watchedLocation = request.intent.completion.location
        #expect(f.movies.movies == [f.watched, expected])
        #expect(f.movies.backlogMovies.isEmpty)
        #expect(try f.persistence.loadMoviesStrict(groupId: f.group) == [f.watched, expected])
        #expect(try f.persistence.loadBacklogMoviesStrict(groupId: f.group).isEmpty)
        #expect(try f.movies.ratingJournal.entries(groupId: f.group).isEmpty)
        #expect(try f.movies.movieDirtyJournal.entriesStrict(groupId: f.group).isEmpty)
        #expect(f.nights.events(for: f.group).first?.completion == request.intent.completion)
        #expect(f.nights.activityByGroup[f.group, default: []].isEmpty)
        #expect(try f.journal.entries()[request.intent.key]?.stage == .finished)
        let repeatResult = await f.coordinator.complete(request)
        #expect(repeatResult.status == .locallyComplete)
        #expect(f.movies.movies == [f.watched, expected])
        await f.cleanup()
    }

    @Test(arguments: [true, false])
    func existingWatchedMovieKeepsDateLocationAndRatings(unknownDate: Bool) async throws {
        let f = try CompletionWorkflowFixture(watchedDate: unknownDate ? nil : CompletionTestData.date)
        try await f.seed()
        let before = try f.persistence.loadMoviesStrict(groupId: f.group)
        let request = try f.request(movieID: f.watched.id)
        let result = await f.coordinator.complete(request)
        #expect(result.status == .locallyComplete)
        #expect(f.movies.movies == before)
        #expect(try f.persistence.loadMoviesStrict(groupId: f.group) == before)
        #expect(f.movies.backlogMovies == [f.backlog])
        #expect(f.nights.events(for: f.group).first?.completion?.actualMovie?.movieId == f.watched.id)
        #expect(f.nights.events(for: f.group).first?.completion?.watchedDate == request.intent.completion.watchedDate)
        #expect(try f.movies.movieDirtyJournal.entriesStrict(groupId: f.group).isEmpty)
        await f.cleanup()
    }

    @Test func explicitNoMovieChangesOnlyTheEventAndNeverCreatesADraft() async throws {
        let f = try CompletionWorkflowFixture()
        try await f.seed()
        let watchedURL = f.persistence.fileURLForTesting(kind: .watchedMovies, groupId: f.group)
        let backlogURL = f.persistence.fileURLForTesting(kind: .backlogMovies, groupId: f.group)
        let beforeWatched = try Data(contentsOf: watchedURL)
        let beforeBacklog = try Data(contentsOf: backlogURL)
        let request = try f.request(withoutMovie: true, location: nil)
        let result = await f.coordinator.complete(request)
        #expect(result.isLocallyComplete)
        #expect(try Data(contentsOf: watchedURL) == beforeWatched)
        #expect(try Data(contentsOf: backlogURL) == beforeBacklog)
        #expect(f.nights.events(for: f.group).first?.completion?.actualMovie == nil)
        #expect(try f.movies.ratingJournal.entries(groupId: f.group).isEmpty)
        let groupFolder = GroupScopedStorage.groupDirectoryURL(root: f.resources.rootURL, groupId: f.group)
        #expect(!FileManager.default.fileExists(atPath: groupFolder.appendingPathComponent("rating_drafts").path))
        await f.cleanup()
    }

    @Test func nilLocationPreservesTheBacklogsExistingLocation() async throws {
        let f = try CompletionWorkflowFixture()
        try await f.seed()
        let result = await f.coordinator.complete(try f.request(location: nil))
        #expect(result.isLocallyComplete)
        #expect(f.movies.movies.first(where: { $0.id == f.backlog.id })?.watchedLocation == f.backlog.watchedLocation)
        #expect(f.nights.events(for: f.group).first?.completion?.location == nil)
        await f.cleanup()
    }

    @Test func deletedSuggestionCannotReconstructOrResolveByItsDisplayName() async throws {
        let f = try CompletionWorkflowFixture()
        try await f.seed()
        f.movies.backlogMovies.removeAll()
        var namesake = f.backlog
        namesake.id = UUID()
        f.movies.backlogMovies = [namesake]
        #expect(throws: MovieNightCompletionWorkflowError.sourceMissing) { _ = try f.request() }
        #expect(try f.journal.entries().isEmpty)
        #expect(f.nights.events(for: f.group).first?.completionPayload == nil)
        #expect(f.movies.movies == [f.watched])
        #expect(f.movies.backlogMovies == [namesake])
        await f.cleanup()
    }

    @Test(arguments: [true, false])
    func duplicateUUIDsAreNeverMergedByTMDbOrName(sharedTMDb: Bool) async throws {
        let f = try CompletionWorkflowFixture()
        try await f.seed()
        var other = f.backlog
        other.id = UUID()
        other.tmdbId = sharedTMDb ? f.backlog.tmdbId : 999
        f.movies.movies.append(other)
        let before = f.movies.movies
        #expect(throws: MovieNightCompletionWorkflowError.duplicateIdentity) { _ = try f.request() }
        #expect(f.movies.movies == before)
        #expect(f.movies.backlogMovies == [f.backlog])
        #expect(try f.journal.entries().isEmpty)
        await f.cleanup()
    }

    @Test(arguments: ["cancelled", "future"])
    func cancellationAndFutureEventsAreRejectedBeforeAcceptance(kind: String) async throws {
        let f = try CompletionWorkflowFixture()
        try await f.seed()
        var event = f.event
        if kind == "cancelled" { event.status = .cancelled }
        else { event.proposedStart = f.control.instant.addingTimeInterval(1) }
        f.nights.eventsByGroup[f.group] = [event]
        f.nights.persist()
        await f.nights.flushPendingPersistence()
        let error = kind == "cancelled" ? MovieNightCompletionWorkflowError.cancelled : .notStarted
        #expect(throws: error) { _ = try f.request() }
        #expect(try f.journal.entries().isEmpty)
        #expect(f.movies.backlogMovies == [f.backlog])
        await f.cleanup()
    }
}
