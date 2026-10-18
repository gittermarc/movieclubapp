import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct AppPushRefreshCompletionTests {
    @Test func failedRequiredRefreshCannotNavigateToCachedTarget() async throws {
        let coordinator = AppPushNavigationCoordinator()
        let probe = PushRefreshCompletionProbe()
        let gate = SnapshotBuildTestGate(), completed = TestEventCounter()
        let request = try #require(AppPushInbox().enqueue(groupID: probe.target.id, kind: "movie", movieID: UUID()))
        defer { gate.release(); coordinator.cancel() }
        coordinator.start(request: request, initialContext: probe.context,
            services: AppPushNavigationServices(resolveGroup: { _ in probe.target }, refresh: { _ in
                await gate.wait()
                throw GroupDiscoveryFailure(kind: .temporary, message: "Die erforderliche Aktualisierung ist fehlgeschlagen.")
            }), currentContext: { probe.context }, protect: { operation in
                probe.protections += 1
                operation()
            }, activate: { group in probe.activate(group) }, complete: { context, message in
                probe.completedContext = context
                probe.message = message
                completed.increment()
            })
        try await dataSafetyEventually("The push never waited for the required refresh") { gate.isHolding }
        #expect(probe.activations == 1 && probe.completedContext == nil)
        gate.release()
        try await completed.wait()
        #expect(probe.completedContext == nil)
        #expect(probe.message == "Die erforderliche Aktualisierung ist fehlgeschlagen.")
        #expect(probe.protections == 1)
    }

    @Test func staleRefreshFailureCannotPublishAfterAToBToA() async throws {
        let coordinator = AppPushNavigationCoordinator()
        let probe = PushRefreshCompletionProbe()
        let gate = SnapshotBuildTestGate(), finishedRead = TestEventCounter()
        let request = try #require(AppPushInbox().enqueue(groupID: probe.target.id))
        var completions = 0
        defer { gate.release(); coordinator.cancel() }
        coordinator.start(request: request, initialContext: probe.context,
            services: AppPushNavigationServices(resolveGroup: { _ in probe.target }, refresh: { _ in
                await gate.wait()
                finishedRead.increment()
                throw GroupDiscoveryFailure(kind: .temporary, message: "Veralteter Fehler")
            }), currentContext: { probe.context }, activate: { group in probe.activate(group) },
            complete: { _, _ in completions += 1 })
        try await dataSafetyEventually("The push never reached its held refresh") { gate.isHolding }
        probe.context = MovieRatingWriteContext(groupId: "other", activationID: UUID())
        probe.context = MovieRatingWriteContext(groupId: probe.target.id, activationID: UUID())
        gate.release()
        try await finishedRead.wait()
        #expect(completions == 0)
    }
}

@MainActor
private final class PushRefreshCompletionProbe {
    let target = GroupContext(id: "push-target", name: "Zielgruppe", scope: .private,
                              zoneName: "group.push-target", ownerName: "owner")
    var context = MovieRatingWriteContext(groupId: "origin", activationID: UUID())
    var completedContext: MovieRatingWriteContext?
    var message: String?
    var activations = 0
    var protections = 0

    func activate(_ group: GroupContext) -> MovieRatingWriteContext {
        activations += 1
        context = MovieRatingWriteContext(groupId: group.id, activationID: UUID())
        return context
    }
}
