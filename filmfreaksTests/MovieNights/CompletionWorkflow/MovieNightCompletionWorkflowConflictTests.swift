import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightCompletionWorkflowConflictTests {
    @Test(arguments: ["delete", "delete-reinsert", "metadata"])
    func sourceChangesPauseTheOriginalOperationInsteadOfRestoringOldData(kind: String) async throws {
        let f = try CompletionWorkflowFixture()
        try await f.seed()
        let request = try f.request()
        f.control.holdAt = .intent
        let action = Task { await f.coordinator.complete(request) }
        try await dataSafetyEventually("Der Auftrag muss vor seiner Filmänderung warten.") { f.control.stepGate.isHolding }
        if kind == "metadata" {
            f.movies.backlogMovies[0].suggestedBy = "Neuere Nutzereingabe"
        } else {
            f.movies.backlogMovies.removeAll()
            if kind == "delete-reinsert" { f.movies.backlogMovies = [f.backlog] }
        }
        let latest = f.movies.backlogMovies
        f.control.stepGate.release()
        let result = await action.value
        #expect(result.status == .conflict)
        #expect(f.movies.backlogMovies == latest)
        #expect(f.movies.movies == [f.watched])
        #expect(f.nights.events(for: f.group).first?.completion == nil)
        #expect(try f.journal.entries()[request.intent.key]?.pauseReason != nil)
        await f.coordinator.resumePending(context: f.movies.ratingWriteContext)
        #expect(f.movies.backlogMovies == latest)
        #expect(f.coordinator.outcomes[request.intent.key]?.status == .conflict)
        await f.cleanup()
    }

    @Test func deletionAfterTransferDoesNotRecreateTheMovieOrFinishTheEvent() async throws {
        let f = try CompletionWorkflowFixture(cloudQueues: true)
        try await f.seed()
        let request = try f.request()
        f.control.holdAt = .movieProgress
        let action = Task { await f.coordinator.complete(request) }
        try await dataSafetyEventually("Der Film muss bestätigt sein, bevor er ausdrücklich gelöscht wird.") { f.control.stepGate.isHolding }
        f.movies.movies.removeAll { $0.id == f.backlog.id }
        f.control.stepGate.release()
        let result = await action.value
        #expect(result.status == .conflict)
        #expect(!f.movies.movies.contains(where: { $0.id == f.backlog.id }))
        #expect(f.nights.events(for: f.group).first?.completion == nil)
        let deletion = try #require(f.movies.movieDirtyJournal.entriesStrict(groupId: f.group).first)
        #expect(deletion.movieId == f.backlog.id && deletion.operation == .delete)
        await f.restart()
        await f.coordinator.resumePending(context: f.movies.ratingWriteContext)
        #expect(!f.movies.movies.contains(where: { $0.id == f.backlog.id }))
        #expect(f.nights.events(for: f.group).first?.completion == nil)
        await f.cleanup()
    }

    @Test func competingEventCompletionIsPreservedAndTheTransferredFilmIsNotRolledBack() async throws {
        let f = try CompletionWorkflowFixture()
        try await f.seed()
        let request = try f.request()
        f.control.holdAt = .movie
        let action = Task { await f.coordinator.complete(request) }
        try await dataSafetyEventually("Der erste Auftrag muss nach der Filmübernahme warten.") { f.control.stepGate.isHolding }
        let competitor = MovieNightCompletionSession(movieStore: f.movies, userStore: f.users, movieNightStore: f.nights)
        let other = try competitor.prepare(eventID: f.event.id, completedAt: f.control.instant,
            watchedDate: f.control.instant.addingTimeInterval(-1_000), location: "Anderer Abschluss")
        _ = try await competitor.commit(other)
        f.control.stepGate.release()
        let result = await action.value
        #expect(result.status == .conflict)
        #expect(f.nights.events(for: f.group).first?.completion == other.completion)
        #expect(f.movies.movies.filter { $0.id == f.backlog.id }.count == 1)
        #expect(f.movies.backlogMovies.isEmpty)
        #expect(try f.journal.entries()[request.intent.key]?.pauseReason != nil)
        await f.cleanup()
    }

    @Test func acceptedOperationDoesNotAdoptNewEventEditsEvenIfTheyAreReverted() async throws {
        let f = try CompletionWorkflowFixture()
        try await f.seed()
        f.control.holdAt = .intent
        let request = try f.request()
        let action = Task { await f.coordinator.complete(request) }
        try await dataSafetyEventually("Die Absicht muss vor dem Eventrundlauf warten.") { f.control.stepGate.isHolding }
        var changed = f.event
        changed.note = "Neue Notiz"
        f.nights.eventsByGroup[f.group] = [changed]
        f.nights.eventsByGroup[f.group] = [f.event]
        f.control.stepGate.release()
        let result = await action.value
        #expect(result.status == .conflict)
        #expect(f.movies.backlogMovies == [f.backlog])
        #expect(f.nights.events(for: f.group).first?.completion == nil)
        await f.cleanup()
    }
}
