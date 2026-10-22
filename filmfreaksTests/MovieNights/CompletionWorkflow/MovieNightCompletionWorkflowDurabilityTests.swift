import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightCompletionWorkflowDurabilityTests {
    @Test(arguments: [MovieNightCompletionOutcome.Boundary.intent, .movie, .movieProgress, .event, .finish])
    func restartAfterEveryStepAdoptsTheOriginalOperation(boundary: MovieNightCompletionOutcome.Boundary) async throws {
        let f = try CompletionWorkflowFixture()
        try await f.seed()
        let request = try f.request()
        f.control.stopAfter = boundary
        let stopped = await f.coordinator.complete(request)
        #expect(stopped.status == .recoverableFailure)
        let persisted = try #require(f.journal.entries()[request.intent.key])
        let originalActivation = f.movies.ratingWriteContext.activationID
        await f.restart()
        #expect(f.movies.ratingWriteContext.activationID != originalActivation)
        let retry = try f.request()
        #expect(retry.intent.id == persisted.id)
        #expect(retry.intent.originalActivationID == originalActivation)
        #expect(retry.eventRequest.context.activationID != originalActivation)
        let result = await f.coordinator.complete(retry)
        #expect(result.isLocallyComplete)
        #expect(result.operationID == persisted.id)
        #expect(f.movies.movies.filter { $0.id == f.backlog.id }.count == 1)
        #expect(f.movies.backlogMovies.isEmpty)
        #expect(f.nights.events(for: f.group).first?.completion == request.intent.completion)
        #expect(f.nights.activityByGroup[f.group, default: []].isEmpty)
        #expect(try f.journal.entries().count == 1)
        await f.cleanup()
    }

    @Test(arguments: [1, 2, 3])
    func workflowJournalWriteFailuresNeverClaimLocalSuccess(occurrence: Int) async throws {
        let f = try CompletionWorkflowFixture()
        try await f.seed()
        let request = try f.request()
        f.files.failWrite("movie-night-completion-workflows.json", occurrence: occurrence)
        let failed = await f.coordinator.complete(request)
        #expect(failed.status == .recoverableFailure)
        if occurrence == 1 { #expect(f.movies.backlogMovies == [f.backlog]) }
        if occurrence < 3 { #expect(f.nights.events(for: f.group).first?.completion == nil) }
        f.files.reset()
        await f.restart()
        let retry = await f.coordinator.complete(try f.request())
        #expect(retry.isLocallyComplete)
        #expect(f.movies.movies.filter { $0.id == f.backlog.id }.count == 1)
        await f.cleanup()
    }

    @Test(arguments: [1, 2, 3])
    func workflowReadBackFailureIsRecoveredFromTheActuallyWrittenBytes(occurrence: Int) async throws {
        let f = try CompletionWorkflowFixture()
        try await f.seed()
        let request = try f.request()
        f.files.failWrite("movie-night-completion-workflows.json", occurrence: occurrence, readBack: true)
        let failed = await f.coordinator.complete(request)
        #expect(failed.status == .recoverableFailure)
        #expect(try f.journal.entries()[request.intent.key]?.id == request.intent.id)
        await f.restart()
        let retry = await f.coordinator.complete(try f.request())
        #expect(retry.isLocallyComplete)
        #expect(retry.operationID == request.intent.id)
        await f.cleanup()
    }

    @Test(arguments: ["watched-1", "backlog-1", "watched-2", "backlog-2"])
    func eachMovieCacheWriteBoundaryIsRecoverable(point: String) async throws {
        let f = try CompletionWorkflowFixture()
        try await f.seed()
        let file = point.hasPrefix("watched") ? "movies_watched.json" : "movies_backlog.json"
        let occurrence = point.hasSuffix("1") ? 1 : 2
        let request = try f.request()
        f.files.failWrite(file, occurrence: occurrence)
        let failed = await f.coordinator.complete(request)
        #expect(failed.status == .recoverableFailure)
        #expect(f.nights.events(for: f.group).first?.completion == nil)
        await f.restart()
        let result = await f.coordinator.complete(try f.request())
        #expect(result.isLocallyComplete)
        var expected = f.backlog
        expected.watchedDate = request.intent.completion.watchedDate
        expected.watchedLocation = request.intent.completion.location
        #expect(f.movies.movies == [f.watched, expected])
        #expect(f.movies.backlogMovies.isEmpty)
        #expect(try f.movies.ratingJournal.entries(groupId: f.group).isEmpty)
        await f.cleanup()
    }

    @Test(arguments: [false, true])
    func movieSaveJournalFailureAndItsReadBackDoNotLoseTheIntention(readBack: Bool) async throws {
        let f = try CompletionWorkflowFixture()
        try await f.seed()
        let request = try f.request()
        f.files.failWrite("movie_cloud_dirty_journal.json", readBack: readBack)
        let failed = await f.coordinator.complete(request)
        #expect(failed.status == .recoverableFailure)
        #expect(f.nights.events(for: f.group).first?.completion == nil)
        await f.restart()
        let result = await f.coordinator.complete(try f.request())
        #expect(result.isLocallyComplete)
        #expect(f.movies.movies.first(where: { $0.id == f.backlog.id })?.ratings == f.backlog.ratings)
        await f.cleanup()
    }

    @Test(arguments: [false, true])
    func eventWriteAndReadBackFailureResumeAfterTheFilmIsAlreadyWatched(readBack: Bool) async throws {
        let f = try CompletionWorkflowFixture()
        try await f.seed()
        let request = try f.request()
        f.files.failWrite("movieNights.json", readBack: readBack)
        let failed = await f.coordinator.complete(request)
        #expect(failed.status == .recoverableFailure)
        #expect(f.movies.backlogMovies.isEmpty)
        #expect(try f.journal.entries()[request.intent.key]?.stage == .movieCommitted)
        await f.restart()
        let result = await f.coordinator.complete(try f.request())
        #expect(result.isLocallyComplete)
        #expect(f.nights.events(for: f.group).first?.completion == request.intent.completion)
        await f.cleanup()
    }

    @Test func localRecoveryMarkerCleanupFailureRetainsAReplayableSave() async throws {
        let f = try CompletionWorkflowFixture()
        try await f.seed()
        f.files.failNextRemoval()
        let request = try f.request()
        let failed = await f.coordinator.complete(request)
        #expect(failed.status == .recoverableFailure)
        let save = try #require(f.movies.movieDirtyJournal.entriesStrict(groupId: f.group).first)
        #expect(save.operation == .save && save.isBacklog == false)
        #expect(save.token == request.intent.transferToken)
        await f.restart()
        let result = await f.coordinator.complete(try f.request())
        #expect(result.isLocallyComplete)
        #expect(try f.movies.movieDirtyJournal.entriesStrict(groupId: f.group).isEmpty)
        await f.cleanup()
    }

    @Test(arguments: ["damaged", "future-version"])
    func unreadableWorkflowFilesAreNeverReplaced(kind: String) async throws {
        let f = try CompletionWorkflowFixture()
        try await f.seed()
        let bytes = kind == "damaged" ? Data("broken-json".utf8) : Data("{\"schemaVersion\":77,\"intents\":{}}".utf8)
        try bytes.write(to: f.journal.fileURL, options: .atomic)
        #expect(throws: (any Error).self) { _ = try f.request() }
        #expect(try Data(contentsOf: f.journal.fileURL) == bytes)
        #expect(f.movies.movies == [f.watched] && f.movies.backlogMovies == [f.backlog])
        await f.cleanup()
    }
}
