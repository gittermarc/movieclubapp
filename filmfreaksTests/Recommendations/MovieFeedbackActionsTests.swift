import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieFeedbackActionsTests {
    private let movie = TMDbMovieResult(id: 307, title: "Lichtspiele", release_date: "2020-03-19",
                                        vote_average: 7, poster_path: nil, backdrop_path: nil)

    @Test func noOptimisticRemovalOrSharedUndoEvenWhenTwoWindowsTapTheSameFilm() async throws {
        let rig = try MovieFeedbackTestRig()
        defer { rig.dispose() }
        let store = rig.makeStore()
        let context = try await rig.loadedContext(store)
        let previous = store.visibility(for: context.writeContext)
        let first = MovieFeedbackActions()
        let second = MovieFeedbackActions()
        rig.files.arm(.holdAfterWrite)
        first.hide(movie, in: store, visibility: previous) { true }
        let writing = Task { @MainActor in
            try await dataSafetyEventually("Missing hide confirmation") { !first.busy }
        }
        try await rig.files.gate.whileHeld(operation: writing) {
            #expect(store.state.isWriting)
            #expect(store.visibility(for: context.writeContext) == previous)
            #expect(first.receipt == nil)
            second.hide(movie, in: store, visibility: previous) { true }
            #expect(second.busy)
        }
        try await dataSafetyEventually("Second window did not finish") { !second.busy }
        let receipt = try #require(first.receipt)
        #expect(receipt.entry.title == "Lichtspiele")
        #expect(receipt.entry.year == 2020)
        #expect(second.receipt == nil)
        #expect(rig.files.writes.value == 1)
        let hidden = store.visibility(for: context.writeContext)
        #expect(hidden.revision != previous.revision)
        #expect(hidden.hiddenIDs == [307])
        await store.load(context: context)
        #expect(store.visibility(for: context.writeContext) == hidden)
        second.undo(receipt, in: store) { true }
        #expect(!second.busy)
        first.undo(receipt, in: store) { true }
        try await dataSafetyEventually("Last undo did not finish") { !first.busy }
        #expect(first.receipt == nil)
        #expect(store.state.snapshot == MovieFeedbackSnapshot(entries: [], exists: true))
    }

    @Test func onlyTheFailingWindowMayRepeatItsHideAndItsUndo() async throws {
        let rig = try MovieFeedbackTestRig()
        defer { rig.dispose() }
        let store = rig.makeStore()
        let context = try await rig.loadedContext(store)
        let initial = store.visibility(for: context.writeContext)
        let local = MovieFeedbackActions()
        let remote = MovieFeedbackActions()
        rig.files.arm(.failReadback)
        local.hide(movie, in: store, visibility: initial) { true }
        try await dataSafetyEventually("Readback failure not delivered") { !local.busy }
        let failed = try #require(local.failure)
        #expect(failed.error == .unconfirmed)
        #expect(store.visibility(for: context.writeContext) == initial)
        remote.retry(failed, in: store)
        #expect(!local.busy && !remote.busy)
        local.retry(failed, in: store)
        try await dataSafetyEventually("Hide retry not confirmed") { !local.busy }
        let receipt = try #require(local.receipt)
        #expect(store.entries == [receipt.entry])
        #expect(rig.files.writes.value == 1)
        rig.files.arm(.failWrite)
        local.undo(receipt, in: store) { true }
        try await dataSafetyEventually("Undo failure not delivered") { !local.busy }
        let undoFailure = try #require(local.failure)
        #expect(store.entries == [receipt.entry])
        #expect(local.receipt == receipt)
        local.retry(undoFailure, in: store)
        try await dataSafetyEventually("Undo retry not confirmed") { !local.busy }
        #expect(local.receipt == nil && local.failure == nil)
        #expect(store.entries.isEmpty)
        #expect(rig.files.writes.value == 2)
    }

    @Test func aReplacedCardCannotCommitOrRetryAndAnOldReceiptCannotRemoveANewHide() async throws {
        let rig = try MovieFeedbackTestRig()
        defer { rig.dispose() }
        let store = rig.makeStore()
        let context = try await rig.loadedContext(store)
        let current = store.visibility(for: context.writeContext)
        let local = MovieFeedbackActions()
        let checks = TestEventCounter()
        local.hide(movie, in: store, visibility: current) {
            checks.increment()
            return checks.value == 1
        }
        try await dataSafetyEventually("Queued action still pending") { !local.busy }
        #expect(checks.value == 2)
        #expect(rig.files.writes.value == 0)
        rig.files.arm(.failWrite)
        let retired = TestEventCounter()
        local.hide(movie, in: store, visibility: current) { retired.value == 0 }
        try await dataSafetyEventually("Local write still pending") { !local.busy }
        let failure = try #require(local.failure)
        retired.increment()
        local.retry(failure, in: store)
        #expect(!local.busy)
        #expect(rig.files.writes.value == 0)
        local.hide(movie, in: store, visibility: current) { true }
        try await dataSafetyEventually("Local hide still pending") { !local.busy }
        let old = try #require(local.receipt)
        let restored = await store.undo(old.entry, context: context)
        #expect(restored)
        let replacement = await store.hide(movieID: movie.id, context: context)
        let new = try #require(replacement)
        #expect(old.entry.changeID != new.changeID)
        local.undo(old, in: store) { true }
        #expect(!local.busy)
        local.reconcile(with: store)
        #expect(local.receipt == nil)
        #expect(store.entries == [new])
    }

    @Test func profileRoundTripRevokesWindowUndoAndGatesTheFirstFrame() async throws {
        let rig = try MovieFeedbackTestRig()
        defer { rig.dispose() }
        let store = rig.makeStore()
        let context = try await rig.loadedContext(store)
        let local = MovieFeedbackActions()
        local.hide(movie, in: store, visibility: store.visibility(for: context.writeContext)) { true }
        try await dataSafetyEventually("Hide still pending") { !local.busy }
        let ticket = try #require(local.receipt)
        rig.users.selectedUser = nil
        #expect(store.visibility(for: context.writeContext) == .anonymous)
        rig.users.selectedUser = MovieTasteClubFixture.strict
        #expect(!store.visibility(for: context.writeContext).isReady)
        let renewed = try await rig.loadedContext(store)
        #expect(renewed != context)
        #expect(store.entries == [ticket.entry])
        local.undo(ticket, in: store) { true }
        #expect(!local.busy)
        local.reconcile(with: store)
        #expect(local.receipt == nil)
        #expect(rig.files.writes.value == 1)
    }

    @Test func returningToTheSamePerspectiveDoesNotRestoreAnEarlierUndoCallback() async throws {
        let rig = try MovieFeedbackTestRig()
        defer { rig.dispose() }
        let store = rig.makeStore()
        let profile = try await rig.loadedContext(store)
        let collection = MovieSearchCollection(store: rig.movies, userStore: rig.users)
        let local = MovieFeedbackActions()
        let perspective = MovieSearchPerspectiveState()
        let initial = perspective.actions
        let origin = MovieFeedbackActions.Origin.discovery(collection.actionContext, generation: initial)
        local.hide(movie, in: store, visibility: store.visibility(for: profile.writeContext), origin: origin) { true }
        try await dataSafetyEventually("No confirmed hide") { !local.busy }
        let receipt = try #require(local.receipt)
        #expect(receipt.origin == origin)
        _ = perspective.select(.personal, saving: nil)
        _ = perspective.select(.club, saving: nil)
        local.undo(receipt, in: store) { perspective.actions == initial }
        #expect(!local.busy)
        #expect(store.entries == [receipt.entry])
        #expect(rig.files.writes.value == 1)
    }
}
