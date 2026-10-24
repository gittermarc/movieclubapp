import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightEditContextTests {
    @Test(arguments: [false, true])
    func groupAndProfileRoundTripsNeverReviveTheOriginalEditor(profile: Bool) async throws {
        try await withMovieNightEditFixture { f in
            let form = try f.editForm()
            form.edit { $0.note = "An die Originalgruppe gebunden" }
            if profile {
                f.users.selectedUser = f.namesake
                f.users.selectedUser = f.member
            } else {
                f.activate("completion-other")
                f.activate(f.group)
            }
            #expect(!form.isCurrent && !form.canSave && !form.canEdit)
            #expect(form.draft.note == "An die Originalgruppe gebunden")
            let result = await form.save()
            #expect(result == nil)
            let saved = try await f.local.loadConfirmed()
            #expect(saved.planningRecords.isEmpty)
        }
    }

    @Test func heldWriteLosesProfileRightsBeforeTheLastCommit() async throws {
        try await withMovieNightEditFixture { f in
            let form = try f.editForm()
            form.edit { $0.note = "Kein spätes Recht" }
            let gate = SnapshotBuildTestGate()
            f.control.accessGate = gate
            let save = Task { await form.save() }
            try await dataSafetyEventually("Zulassung muss gehalten sein.") { gate.isHolding }
            f.users.selectedUser = f.namesake
            f.users.selectedUser = f.member
            gate.release()
            let result = await save.value
            #expect(result == nil && !form.isCurrent && !form.isComplete)
            #expect(form.draft.note == "Kein spätes Recht")
            let saved = try await f.local.loadConfirmed()
            #expect(saved.planningRecords.isEmpty)
        }
    }

    @Test func newAccountRoutingOrMembershipCannotAdoptTheOriginalEditor() async throws {
        try await withMovieNightEditFixture { f in
            let form = try f.editForm()
            form.edit { $0.note = "Ticket ist Teil des Auftrags" }
            f.control.ticket = GroupDiscoveryTicket(requestID: UUID(), runtimeID: UUID(), contextRevision: UUID())
            #expect(!form.isCurrent && !form.canSave)
            let fresh = try f.editForm()
            f.users.users = [f.namesake]
            f.users.users = [f.member, f.namesake]
            #expect(!fresh.isCurrent)
            let saved = try await f.local.loadConfirmed()
            #expect(saved.planningRecords.isEmpty)
        }
    }

    @Test func currentNonProposerCancelledCompletedAndOpaqueEventsCannotOpenAnEditor() async throws {
        try await withMovieNightEditFixture { f in
            f.users.selectedUser = f.namesake
            #expect(throws: (any Error).self) { try f.editForm() }
            f.users.selectedUser = f.member
            var cancelled = f.event
            cancelled.status = .cancelled
            try await f.seedEditEvent(cancelled)
            #expect(throws: (any Error).self) { try f.editForm() }
            let completed = try CompletionTestData.completed(f.event)
            try await f.seedEditEvent(completed)
            #expect(throws: (any Error).self) { try f.editForm() }
        }
        try await withMovieNightEditFixture { f in
            var opaque = f.event
            opaque.planningPayload = .init(cloudString: "{\"schemaVersion\":99}")
            try await f.seedEditEvent(opaque)
            #expect(throws: (any Error).self) { try f.editForm() }
            let bytes = opaque.planningPayload
            #expect(try f.currentPlanningEvent().planningPayload == bytes)
        }
    }
}
