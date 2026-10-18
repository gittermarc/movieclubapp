import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct AppPushNavigationCoordinatorTests {
    @Test func waitsForRefreshAndFreshProtectionBeforeCommittingOnce() async throws {
        let coordinator = AppPushNavigationCoordinator(), refreshGate = SnapshotBuildTestGate()
        let probe = PushNavigationProbe(), completed = TestEventCounter()
        let request = try #require(AppPushInbox().enqueue(groupID: "b", kind: "movie", movieID: UUID()))
        defer { refreshGate.release(); coordinator.cancel() }
        coordinator.start(request: request, initialContext: probe.context,
            services: AppPushNavigationServices(resolveGroup: { _ in Self.group("b") }, refresh: { _ in
                probe.refreshes += 1
                await refreshGate.wait()
            }), currentContext: { probe.context }, protect: { operation in
                probe.protections += 1
                operation()
            }, activate: { group in
                probe.activations += 1
                probe.context = MovieRatingWriteContext(groupId: group.id, activationID: UUID())
                return probe.context
            }, complete: { context, message in
                probe.completedContext = context
                probe.message = message
                completed.increment()
            })
        try await dataSafetyEventually("Push never reached its injected refresh") { refreshGate.isHolding }
        #expect(probe.activations == 1 && probe.refreshes == 1 && probe.protections == 1)
        #expect(probe.completedContext == nil)
        refreshGate.release()
        try await completed.wait()
        #expect(probe.completedContext == probe.context)
        #expect(probe.protections == 2 && probe.message == nil)
    }

    @Test func inaccessibleOrMalformedGroupNeverActivatesOrRefreshes() async throws {
        for mode in ["unknown", "permission", "malformed"] {
            let coordinator = AppPushNavigationCoordinator(), probe = PushNavigationProbe(), finished = TestEventCounter()
            let request = try #require(AppPushInbox().enqueue(groupID: UUID().uuidString))
            coordinator.start(request: request, initialContext: probe.context,
                services: AppPushNavigationServices(resolveGroup: { id in
                    if mode == "permission" { throw AppPushNavigationError.noPermission }
                    if mode == "unknown" { throw AppPushNavigationError.unknownGroup }
                    return GroupContext(id: id, name: "Bad routing", scope: .shared, zoneName: "", ownerName: "")
                }, refresh: { _ in probe.refreshes += 1 }), currentContext: { probe.context },
                activate: { _ in probe.activations += 1; return probe.context },
                complete: { context, message in
                    probe.completedContext = context; probe.message = message; finished.increment()
                })
            try await finished.wait()
            #expect(probe.activations == 0 && probe.refreshes == 0)
            #expect(probe.completedContext == nil && probe.message != nil)
            coordinator.cancel()
        }
    }

    @Test func oldResolutionCannotReactivateAfterAToBToA() async throws {
        let coordinator = AppPushNavigationCoordinator(), gate = SnapshotBuildTestGate(), finished = TestEventCounter()
        let probe = PushNavigationProbe()
        let request = try #require(AppPushInbox().enqueue(groupID: "b"))
        defer { gate.release(); coordinator.cancel() }
        coordinator.start(request: request, initialContext: probe.context,
            services: AppPushNavigationServices(resolveGroup: { _ in
                await gate.wait(); finished.increment(); return Self.group("b")
            }, refresh: { _ in probe.refreshes += 1 }), currentContext: { probe.context },
            activate: { _ in probe.activations += 1; return probe.context },
            complete: { context, _ in probe.completedContext = context })
        try await dataSafetyEventually("Group resolution never reached its gate") { gate.isHolding }
        probe.context = MovieRatingWriteContext(groupId: "b", activationID: UUID())
        probe.context = MovieRatingWriteContext(groupId: "a", activationID: UUID())
        gate.release()
        try await finished.wait()
        #expect(probe.activations == 0 && probe.refreshes == 0 && probe.completedContext == nil)
    }

    @Test func contextChangeDuringRefreshDiscardsTheOldResultEvenIfTheGroupIDReturns() async throws {
        let coordinator = AppPushNavigationCoordinator(), gate = SnapshotBuildTestGate(), finished = TestEventCounter()
        let probe = PushNavigationProbe()
        let request = try #require(AppPushInbox().enqueue(groupID: "a"))
        defer { gate.release(); coordinator.cancel() }
        coordinator.start(request: request, initialContext: probe.context,
            services: AppPushNavigationServices(resolveGroup: { _ in Self.group("a") }, refresh: { _ in
                await gate.wait(); finished.increment()
            }), currentContext: { probe.context }, activate: { _ in probe.context },
            complete: { context, _ in probe.completedContext = context })
        try await dataSafetyEventually("Push refresh never reached its gate") { gate.isHolding }
        probe.context = MovieRatingWriteContext(groupId: "b", activationID: UUID())
        probe.context = MovieRatingWriteContext(groupId: "a", activationID: UUID())
        gate.release()
        try await finished.wait()
        #expect(probe.completedContext == nil)
    }

    @Test func aSupersededProtectedCallbackHasNoActivationAuthority() async throws {
        let coordinator = AppPushNavigationCoordinator(), protected = TestEventCounter()
        let probe = PushNavigationProbe()
        var held: (@MainActor () -> Void)?
        let request = try #require(AppPushInbox().enqueue(groupID: "b"))
        coordinator.start(request: request, initialContext: probe.context,
            services: AppPushNavigationServices(resolveGroup: { _ in Self.group("b") },
                refresh: { _ in probe.refreshes += 1 }), currentContext: { probe.context },
            protect: { operation in held = operation; protected.increment() },
            activate: { _ in probe.activations += 1; return probe.context },
            complete: { context, _ in probe.completedContext = context })
        try await protected.wait()
        coordinator.cancel()
        held?()
        #expect(probe.activations == 0 && probe.refreshes == 0 && probe.completedContext == nil)
    }

    private static func group(_ id: String) -> GroupContext {
        GroupContext(id: id, name: id, scope: .private, zoneName: "group.\(id)", ownerName: "owner")
    }
}

@MainActor
private final class PushNavigationProbe {
    var context = MovieRatingWriteContext(groupId: "a", activationID: UUID())
    var completedContext: MovieRatingWriteContext?
    var message: String?
    var activations = 0
    var refreshes = 0
    var protections = 0
}
