import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct AppRefreshLivePushAdmissionTests {
    @Test func protectedActivationAndDelayedMetadataNotificationDoNotPauseAValidPushBeforeItsSharedRefresh() async throws {
        let probe = AppRefreshIntegrationProbe(), movieGate = SnapshotBuildTestGate()
        let target = GroupDiscoveryTestFixtures.context()
        var previous = target
        previous.name = "Früherer Gruppenname"
        GroupDiscoveryTestFixtures.cache(previous, in: probe.resources.defaults, center: probe.notificationCenter)
        probe.reader.add(target)
        probe.activate("origin")
        probe.gate = movieGate
        probe.heldStage = "movies"
        let groups = probe.groups
        let originalRuntime = groups.discoveryTicket.runtimeID
        let app = AppRefreshCoordinator(services: probe.services(), maxAutomaticRetries: 0)
        app.contextDidChange(probe.context)
        let push = AppPushNavigationCoordinator(), completed = TestEventCounter()
        var activations = 0, protections = 0, failures = 0, completions = 0
        var completedContext: MovieRatingWriteContext?
        var completedMessage: String?
        let services = AppPushNavigationServices.live(
            groupStore: groups,
            currentContext: { probe.context },
            refresh: { await app.request(reason: .push, context: $0) },
            onFailure: { _ in failures += 1; return false }
        )
        let request = try #require(AppPushInbox().enqueue(groupID: target.id, kind: "movie", movieID: UUID()))
        defer {
            movieGate.release(); push.cancel(); app.cancelAll()
            try? probe.cleanup()
        }

        push.start(
            request: request, initialContext: probe.context, services: services,
            currentContext: { probe.context },
            protect: { operation in
                protections += 1
                operation()
                if protections == 1 {
                    // A queued metadata notification can run after the protected
                    // mutation and before the freshly scheduled refresh task.
                    probe.notificationCenter.post(name: .groupContextDidUpsert, object: nil,
                        userInfo: ["groupId": target.id])
                }
            },
            activate: { group in
                activations += 1
                GroupContextStore.upsert(group, defaults: probe.resources.defaults,
                                         notificationCenter: probe.notificationCenter)
                probe.activate(group.id)
                app.contextDidChange(probe.context)
                return probe.context
            },
            complete: { context, message in
                completions += 1
                completedContext = context
                completedMessage = message
                completed.increment()
            }
        )
        try await dataSafetyEventually("The valid push was paused before the actual shared movie read") {
            movieGate.isHolding
        }
        #expect(activations == 1 && failures == 0 && completions == 0)
        #expect(groups.discoveryTicket.runtimeID == originalRuntime)
        #expect(probe.discoveryCalls == 1)
        #expect(probe.stages == ["movies"])

        movieGate.release()
        try await completed.wait()

        #expect(completedContext == probe.context && completedMessage == nil)
        #expect(activations == 1 && failures == 0 && completions == 1)
        #expect(protections == 2)
        #expect(probe.stages == ["movies", "members", "movieNights", "goals"])
        #expect(probe.maximumActiveStages == 1)
        #expect(groups.discoveryTicket.runtimeID == originalRuntime)
        #expect(groups.canUseCloudActions(for: target))
        #expect(services.isGroupResolutionCurrent())
        #expect(probe.reader.requestedRoots.count >= 3)
        #expect(GroupContextStore.context(forGroupId: target.id, defaults: probe.resources.defaults) == target)
    }
}
