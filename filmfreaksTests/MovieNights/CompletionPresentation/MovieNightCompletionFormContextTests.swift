import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightCompletionFormContextTests {
    @Test(arguments: ["profile", "group", "membership"])
    func aRoundTripBeforeConfirmationCannotReviveInputs(kind: String) async throws {
        let f = try CompletionWorkflowFixture()
        try await f.seed()
        let form = try MovieNightCompletionFormModel(event: f.event, coordinator: f.coordinator)
        form.edit { $0.location = "Alte Eingaben" }
        roundTrip(kind, f: f)
        #expect(form.invalidated && !form.canConfirm && !form.canEdit)
        form.edit { $0.choice = .withoutMovie }
        #expect(form.draft.choice == .movie(f.backlog.id))
        await form.confirm()
        #expect(form.result == nil)
        #expect(try f.journal.entries().isEmpty)
        #expect(f.movies.movies == [f.watched] && f.movies.backlogMovies == [f.backlog])
        await f.cleanup()
    }

    @Test(arguments: ["profile", "group", "membership"], [MovieNightCompletionOutcome.Boundary.intent, .movie])
    func aRoundTripDuringCommitSuppressesOldFeedbackAndKeepsAcceptedWork(kind: String,
        boundary: MovieNightCompletionOutcome.Boundary) async throws {
        let f = try CompletionWorkflowFixture()
        try await f.seed()
        let form = try MovieNightCompletionFormModel(event: f.event, coordinator: f.coordinator)
        let operation = form.operationID
        f.control.holdAt = boundary
        let task = Task { await form.confirm() }
        try await dataSafetyEventually("Das Formular muss seine kontrollierte Commitgrenze erreichen.") { f.control.stepGate.isHolding }
        #expect(form.isCommitting && !form.canConfirm && !form.canEdit)
        roundTrip(kind, f: f)
        f.control.stepGate.release()
        await task.value
        #expect(form.invalidated && form.result == nil)
        #expect(form.message?.contains("erneut") == true)
        #expect(try f.journal.entries().values.first?.id == operation)
        #expect(f.nights.events(for: f.group).first?.completion == nil)
        f.control.holdAt = nil
        let fresh = try MovieNightCompletionFormModel(event: f.event, coordinator: f.coordinator)
        #expect(fresh.operationID == operation)
        await fresh.confirm()
        #expect(fresh.result?.isLocallyComplete == true)
        #expect(fresh.result?.operationID == operation)
        await f.cleanup()
    }

    @Test func aChangedEventCannotBeConfirmedThroughAnOldForm() async throws {
        let f = try CompletionWorkflowFixture()
        try await f.seed()
        let form = try MovieNightCompletionFormModel(event: f.event, coordinator: f.coordinator)
        var changed = f.event
        changed.proposedStart = f.control.instant.addingTimeInterval(600)
        changed.updatedAt = f.control.instant
        f.nights.eventsByGroup[f.group] = [changed]
        await form.confirm()
        #expect(form.result == nil && form.message != nil)
        #expect(try f.journal.entries().isEmpty)
        #expect(f.movies.backlogMovies == [f.backlog])
        await f.cleanup()
    }

    @Test func sourceRemovalAndReinsertionRequireAnExplicitFreshSelection() async throws {
        let f = try CompletionWorkflowFixture()
        try await f.seed()
        let form = try MovieNightCompletionFormModel(event: f.event, coordinator: f.coordinator)
        f.movies.backlogMovies = []
        f.movies.backlogMovies = [f.backlog]
        #expect(!form.canConfirm && form.selectionIssue != nil)
        form.edit { $0.location = "Eine Ortsänderung erteilt keine neuen Filmrechte" }
        #expect(!form.canConfirm)
        await form.confirm()
        #expect(try f.journal.entries().isEmpty)
        form.select(.movie(f.backlog.id))
        #expect(form.canConfirm)
        await form.confirm()
        #expect(form.result?.isLocallyComplete == true)
        await f.cleanup()
    }

    @Test func changedAuthorizationDuringCommitShowsNoOldSuccessAndRetriesTheSameIntent() async throws {
        let f = try CompletionWorkflowFixture()
        try await f.seed()
        let form = try MovieNightCompletionFormModel(event: f.event, coordinator: f.coordinator)
        let operation = form.operationID
        f.control.holdAt = .intent
        let task = Task { await form.confirm() }
        try await dataSafetyEventually("Die lokale Absicht muss vor dem Autoritätswechsel angenommen sein.") { f.control.stepGate.isHolding }
        f.control.ticket = .init(requestID: UUID(), runtimeID: UUID(), contextRevision: UUID())
        f.control.stepGate.release()
        await task.value
        #expect(form.result == nil && form.message?.contains("Schreibberechtigung") == true)
        #expect(!form.invalidated && !form.canEdit)
        #expect(try f.journal.entries().values.first?.id == operation)
        #expect(f.movies.backlogMovies == [f.backlog])
        f.control.holdAt = nil
        await form.confirm()
        #expect(form.result?.isLocallyComplete == true && form.result?.operationID == operation)
        await f.cleanup()
    }

    private func roundTrip(_ kind: String, f: CompletionWorkflowFixture) {
        switch kind {
        case "group": f.activate("completion-other"); f.activate(f.group)
        case "membership": f.users.users = [f.namesake]; f.users.users = [f.member, f.namesake]
        default: f.users.selectedUser = f.namesake; f.users.selectedUser = f.member
        }
    }
}
