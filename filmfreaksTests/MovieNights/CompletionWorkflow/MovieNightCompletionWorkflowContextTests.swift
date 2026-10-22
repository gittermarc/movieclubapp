import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightCompletionWorkflowContextTests {
    @Test(arguments: [MovieNightCompletionOutcome.Boundary.intent, .movie])
    func groupRoundTripRevokesOldRightsAndFreshActionAdoptsAcceptedWork(boundary: MovieNightCompletionOutcome.Boundary) async throws {
        let f = try CompletionWorkflowFixture()
        try await f.seed()
        let request = try f.request()
        f.control.holdAt = boundary
        let action = Task { await f.coordinator.complete(request) }
        try await dataSafetyEventually("Der Ablauf muss seine kontrollierte Teilgrenze erreichen.") { f.control.stepGate.isHolding }
        f.activate("completion-other")
        f.activate(f.group)
        f.control.stepGate.release()
        let result = await action.value
        #expect(result.status == .invalidAction)
        #expect(f.coordinator.outcomes[request.intent.key] == nil)
        #expect(try f.journal.entries()[request.intent.key]?.id == request.intent.id)
        #expect(try f.persistence.loadMoviesStrict(groupId: "completion-other").isEmpty)
        #expect(try f.persistence.loadBacklogMoviesStrict(groupId: "completion-other").isEmpty)
        f.control.holdAt = nil
        let fresh = try f.request()
        #expect(fresh.intent.id == request.intent.id)
        let resumed = await f.coordinator.complete(fresh)
        #expect(resumed.isLocallyComplete)
        await f.cleanup()
    }

    @Test(arguments: ["profile", "members", "access"])
    func profileMembershipAndAccessRoundTripsCannotRestoreOldRights(kind: String) async throws {
        let f = try CompletionWorkflowFixture()
        try await f.seed()
        let request = try f.request()
        f.control.holdAt = .intent
        let action = Task { await f.coordinator.complete(request) }
        try await dataSafetyEventually("Die Absicht muss vor dem Kontextwechsel gesichert sein.") { f.control.stepGate.isHolding }
        switch kind {
        case "profile":
            f.users.selectedUser = f.namesake
            f.users.selectedUser = f.member
        case "members":
            f.users.users = [f.namesake]
            f.users.users = [f.member, f.namesake]
        default:
            f.control.allowed = false
            f.control.ticket = .init(requestID: UUID(), runtimeID: UUID(), contextRevision: UUID())
            f.control.allowed = true
        }
        f.control.stepGate.release()
        let result = await action.value
        #expect(result.status == .invalidAction)
        #expect(f.movies.movies == [f.watched])
        #expect(f.movies.backlogMovies == [f.backlog])
        #expect(f.nights.events(for: f.group).first?.completion == nil)
        #expect(f.coordinator.outcomes[request.intent.key] == nil)
        await f.cleanup()
    }

    @Test func foreignGroupAndLocalContextAreNotAliasesForANamedDefaultGroup() async throws {
        let f = try CompletionWorkflowFixture()
        try await f.seed()
        let request = try f.request()
        f.activate(nil)
        #expect(throws: MovieNightCompletionWorkflowError.unavailable) { _ = try f.request() }
        f.activate("default")
        #expect(throws: MovieNightCompletionWorkflowError.unavailable) { _ = try f.request() }
        let result = await f.coordinator.complete(request)
        #expect(result.status == .invalidAction)
        #expect(try f.journal.entries().isEmpty)
        f.activate(f.group)
        var foreign = f.backlog
        foreign.groupId = "completion-other"
        f.movies.backlogMovies = [foreign]
        #expect(throws: MovieNightCompletionWorkflowError.sourceChanged) { _ = try f.request() }
        await f.cleanup()
    }

    @Test func failedWritePermissionCannotAcceptOrMoveAnything() async throws {
        let f = try CompletionWorkflowFixture()
        try await f.seed()
        f.control.accessError = GroupDiscoveryFailure(kind: .permissionDenied, message: "Nur lesen")
        let result = await f.coordinator.complete(try f.request())
        #expect(result.status == .invalidAction)
        #expect(try f.journal.entries().isEmpty)
        #expect(f.movies.movies == [f.watched] && f.movies.backlogMovies == [f.backlog])
        await f.cleanup()
    }

    @Test func permissionReadFinishingAfterAProfileSwitchHasNoPublicationRights() async throws {
        let f = try CompletionWorkflowFixture()
        try await f.seed()
        let gate = SnapshotBuildTestGate()
        f.control.accessGate = gate
        let request = try f.request()
        let action = Task { await f.coordinator.complete(request) }
        try await dataSafetyEventually("Die lokale Zugriffsquelle muss angehalten sein.") { gate.isHolding }
        f.users.selectedUser = f.namesake
        f.users.selectedUser = f.member
        gate.release()
        let result = await action.value
        #expect(result.status == .invalidAction)
        #expect(try f.journal.entries().isEmpty)
        #expect(f.coordinator.outcomes[request.intent.key] == nil)
        await f.cleanup()
    }

    @Test func restoredWorkNeverChangesTheSelectedGroupOrProfile() async throws {
        let f = try CompletionWorkflowFixture()
        try await f.seed()
        f.control.stopAfter = .intent
        let request = try f.request()
        _ = await f.coordinator.complete(request)
        await f.restart()
        f.users.selectedUser = f.namesake
        await f.coordinator.resumePending(context: f.movies.ratingWriteContext)
        #expect(f.users.selectedUser?.id == f.namesake.id)
        #expect(f.movies.backlogMovies == [f.backlog])
        f.activate("completion-other")
        await f.coordinator.resumePending(context: f.movies.ratingWriteContext)
        #expect(f.movies.currentGroupId == "completion-other")
        #expect(try f.journal.entries()[request.intent.key]?.stage == .accepted)
        f.activate(f.group)
        await f.coordinator.resumePending(context: f.movies.ratingWriteContext)
        #expect(f.movies.backlogMovies.isEmpty)
        #expect(f.nights.events(for: f.group).first?.completion?.completionID == request.intent.id)
        await f.cleanup()
    }
}
