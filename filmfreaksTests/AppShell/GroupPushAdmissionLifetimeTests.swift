import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct GroupPushAdmissionLifetimeTests {
    @Test func successfulActivationCanAdvanceItsOwnRoutingRevisionBeforeTheFinalRefresh() async throws {
        let suite = try TestUserDefaultsSuite(), center = NotificationCenter()
        let reader = GroupDiscoveryTestReader(), coordinator = AppPushNavigationCoordinator()
        let probe = GroupPushAdmissionProbe(), completed = TestEventCounter()
        var previous = probe.target
        previous.name = "Vorheriger Gruppenname"
        GroupDiscoveryTestFixtures.cache(previous, in: suite.defaults, center: center)
        reader.add(probe.target)
        let groups = CloudKitGroupStore(reader: reader, defaults: suite.defaults, notificationCenter: center)
        var ticket = groups.discoveryTicket
        var activationChangedRevision = false
        let services = AppPushNavigationServices(resolveGroup: { id in
            ticket = groups.discoveryTicket
            return try await groups.resolveAccessiblePushGroup(id)
        }, refresh: { _ in probe.refreshes += 1 }, isGroupResolutionCurrent: { groups.isCurrent(ticket) },
            didActivateGroup: { ticket = groups.discoveryTicket })
        let request = try #require(AppPushInbox().enqueue(groupID: probe.target.id))
        defer { coordinator.cancel() }
        coordinator.start(request: request, initialContext: probe.context,
            services: services, currentContext: { probe.context }, activate: { group in
                GroupContextStore.upsert(group, defaults: suite.defaults, notificationCenter: center)
                activationChangedRevision = !groups.isCurrent(ticket)
                return probe.activate(group)
            }, complete: { probe.finish($0, $1); completed.increment() })
        try await completed.wait()
        #expect(activationChangedRevision)
        #expect(probe.activations == 1 && probe.refreshes == 1 && probe.completions == 1)
        #expect(probe.completedContext == probe.context && probe.message == nil)
        #expect(groups.isCurrent(ticket))
        #expect(GroupContextStore.context(forGroupId: probe.target.id, defaults: suite.defaults) == probe.target)
    }

    @Test func revokedAdmissionCannotActivateAfterAnEditorCheckpointWasHeld() async throws {
        let coordinator = AppPushNavigationCoordinator(), probe = GroupPushAdmissionProbe()
        let protectionEntered = TestEventCounter()
        var held: (@MainActor () -> Void)?
        let request = try #require(AppPushInbox().enqueue(groupID: probe.target.id))
        defer { coordinator.cancel() }
        coordinator.start(request: request, initialContext: probe.context,
            services: probe.services(), currentContext: { probe.context },
            protect: { operation in held = operation; protectionEntered.increment() },
            activate: { probe.activate($0) }, complete: { probe.finish($0, $1) })
        try await protectionEntered.wait()
        probe.authorityCurrent = false
        held?()
        #expect(probe.activations == 0 && probe.refreshes == 0)
        #expect(probe.completions == 1 && probe.completedContext == nil)
        #expect(probe.message == AppPushNavigationError.temporarilyUnavailable.localizedDescription)
    }

    @Test func revokedAdmissionDuringRefreshCannotFinishNavigation() async throws {
        let coordinator = AppPushNavigationCoordinator(), probe = GroupPushAdmissionProbe()
        let gate = SnapshotBuildTestGate(), refreshEntered = TestEventCounter(), completed = TestEventCounter()
        let request = try #require(AppPushInbox().enqueue(groupID: probe.target.id))
        defer { gate.release(); coordinator.cancel() }
        let services = AppPushNavigationServices(resolveGroup: { _ in probe.target }, refresh: { _ in
            probe.refreshes += 1
            refreshEntered.increment()
            await gate.wait()
        }, isGroupResolutionCurrent: { probe.authorityCurrent })
        coordinator.start(request: request, initialContext: probe.context,
            services: services, currentContext: { probe.context }, activate: { probe.activate($0) },
            complete: { probe.finish($0, $1); completed.increment() })
        try await refreshEntered.wait()
        probe.authorityCurrent = false
        gate.release()
        try await completed.wait()
        #expect(probe.activations == 1 && probe.refreshes == 1)
        #expect(probe.completions == 1 && probe.completedContext == nil)
        #expect(probe.message == AppPushNavigationError.temporarilyUnavailable.localizedDescription)
    }

    @Test func revokedAdmissionCannotCommitAfterTheFinalCheckpointWasHeld() async throws {
        let coordinator = AppPushNavigationCoordinator(), probe = GroupPushAdmissionProbe()
        let finalProtectionEntered = TestEventCounter()
        var protections = 0
        var held: (@MainActor () -> Void)?
        let request = try #require(AppPushInbox().enqueue(groupID: probe.target.id))
        defer { coordinator.cancel() }
        coordinator.start(request: request, initialContext: probe.context,
            services: probe.services(), currentContext: { probe.context }, protect: { operation in
                protections += 1
                if protections == 1 { operation() }
                else { held = operation; finalProtectionEntered.increment() }
            }, activate: { probe.activate($0) }, complete: { probe.finish($0, $1) })
        try await finalProtectionEntered.wait()
        probe.authorityCurrent = false
        held?()
        #expect(protections == 2 && probe.activations == 1 && probe.refreshes == 1)
        #expect(probe.completions == 1 && probe.completedContext == nil)
        #expect(probe.message == AppPushNavigationError.temporarilyUnavailable.localizedDescription)
    }
}

@MainActor
private final class GroupPushAdmissionProbe {
    var context = MovieRatingWriteContext(groupId: "origin", activationID: UUID())
    let target = GroupDiscoveryTestFixtures.context()
    var authorityCurrent = true
    var activations = 0
    var refreshes = 0
    var completions = 0
    var completedContext: MovieRatingWriteContext?
    var message: String?

    func services() -> AppPushNavigationServices {
        AppPushNavigationServices(resolveGroup: { [self] _ in target },
            refresh: { [self] _ in refreshes += 1 }, isGroupResolutionCurrent: { [self] in authorityCurrent })
    }

    func activate(_ group: GroupContext) -> MovieRatingWriteContext {
        activations += 1
        context = MovieRatingWriteContext(groupId: group.id, activationID: UUID())
        return context
    }

    func finish(_ context: MovieRatingWriteContext?, _ message: String?) {
        completions += 1
        completedContext = context
        self.message = message
    }
}
