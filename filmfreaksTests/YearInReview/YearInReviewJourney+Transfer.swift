#if DEBUG && targetEnvironment(simulator)
import Foundation
internal import SwiftUI
import Testing
@testable import filmfreaks

@MainActor
extension YearInReviewJourney {
    /// Planning uses the local fixture. Connect its three offline queues before transfer.
    private func install() {
        f.installQueues()
        f.movies.configureRatingSync(transport: transport)
        f.movies.restoreAllPendingRatings()
    }

    func restart() async throws {
        let context = f.movies.ratingWriteContext
        let prior = try f.nightJournal.entriesConfirmed(groupId: f.group)
        await f.restart()
        install()
        try #require(f.movies.ratingWriteContext.activationID != context.activationID)
        try #require(f.users.selectedUser?.id == f.member.id)
        let restored = try f.nightJournal.entriesConfirmed(groupId: f.group)
        #expect(restored == prior)
        let event = try #require(f.nights.events(for: f.group).first)
        let completion = try #require(event.completion)
        let queue = try #require(f.nights.cloudSyncCoordinator)
        let queued = queue.hasPendingCompletion(eventID: event.id, groupID: f.group,
                                                 completionID: completion.completionID)
        #expect(queued && completion.actualMovie?.movieId == f.backlog.id)
    }

    func completeNight() async throws -> MovieNightEvent {
        let plan = try await f.createAndAdoptDatePoll()
        let proposed = try f.event(plan.resultEvent.id)
        try #require(proposed.proposedStart == screening)
        try await f.answer(proposed, as: f.member, decision: .accepted)
        let film = try await f.createAndAdoptFilmPoll(event: proposed)
        let chosen = try f.event(proposed.id)
        try #require(film.filmDecision?.selectedMovie.movieId == f.backlog.id)
        try #require(chosen.suggestedMovie?.movieId == f.backlog.id)
        install()
        try await check(.backlog)

        move(to: "2026-12-31T23:00:00Z")
        let request = try f.request(event: chosen)
        let outcome = await f.coordinator.complete(request)
        try #require(outcome.status == .syncPending)
        let finished = try f.event(chosen.id)
        let completion = try #require(finished.completion)
        #expect(completion.actualMovie?.movieId == f.backlog.id)
        #expect(completion.watchedDate == screening)
        let token = try movieToken()
        let ledger = try f.journal.entries()
        #expect(token == request.intent.transferToken)
        #expect(ledger[request.intent.key]?.stage == .finished)
        let nightWrites = try f.nightJournal.entriesConfirmed(groupId: f.group)
        #expect(!nightWrites.isEmpty)
        let disk = try await f.local.loadConfirmed()
        #expect(disk.pendingCompletionIDs[completion.storageKey] == completion.completionID)
        #expect(disk.eventsByGroup[f.group]?.first { $0.id == chosen.id }?.completion == completion)
        return finished
    }

    func movieToken() throws -> UUID {
        let writes = try f.movies.movieDirtyJournal.entriesStrict(groupId: f.group)
        try #require(writes.count == 1)
        let write = try #require(writes.first)
        #expect(write.movieId == f.backlog.id && write.operation == .save && write.isBacklog == false)
        return write.token
    }

    func correctWatchedDay() throws {
        let store: MovieStore = f.movies
        let id = f.backlog.id
        let current = try #require(store.movies.first { $0.id == id })
        let binding = Binding<Movie>(
            get: { store.movies.first { $0.id == id } ?? current },
            set: { updated in
                guard let index = store.movies.firstIndex(where: { $0.id == id }) else { return }
                store.movies[index] = updated
            })
        let editor = MovieDetailPersonalInfoEditor()
        editor.appear(movie: binding, isBacklog: false, store: store)
        editor.beginDateSelection(for: editor.target, today: f.now)
        let selection = try #require(editor.dateSelection)
        try #require(selection.originalDate == screening)
        editor.confirmDateSelection(selection, date: correction)
        #expect(editor.dateError == nil && editor.dateSelection == nil)
        #expect(binding.wrappedValue.watchedDate == correction)
        let writes = try f.movies.movieDirtyJournal.entriesStrict(groupId: f.group)
        #expect(writes.first?.movie?.watchedDate == correction)
        editor.invalidate()
    }
}
#endif
