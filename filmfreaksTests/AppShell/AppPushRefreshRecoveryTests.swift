import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct AppPushRefreshRecoveryTests {
    @Test func transientFailureKeepsTheExclusiveRequestUntilASuccessfulRetry() async throws {
        let inbox = AppPushInbox(), coordinator = AppPushNavigationCoordinator()
        let window = UUID(), deferred = TestEventCounter(), completed = TestEventCounter()
        let group = GroupContext(id: "group-a", name: "Gruppe A", scope: .private,
                                 zoneName: "group.group-a", ownerName: "owner")
        let context = MovieRatingWriteContext(groupId: group.id, activationID: UUID())
        let request = try #require(inbox.enqueue(groupID: group.id, kind: "rating", movieID: UUID()))
        #expect(inbox.claim(windowID: window, isReady: true) == request)
        var completions = 0
        defer { coordinator.cancel() }
        coordinator.start(request: request, initialContext: context,
            services: AppPushNavigationServices(resolveGroup: { _ in group }, refresh: { _ in
                throw GroupDiscoveryFailure(kind: .temporary, message: "Offline")
            }, onFailure: { _ in
                inbox.release(windowID: window, pauseDelivery: true, waitingForRefresh: true)
                deferred.increment()
                return true
            }), currentContext: { context }, activate: { _ in context }, complete: { _, _ in
                completions += 1
            })
        try await deferred.wait()
        #expect(inbox.pendingCount == 1 && inbox.deliveryPaused)
        #expect(inbox.claim(windowID: UUID(), isReady: true) == nil)
        #expect(completions == 0)

        inbox.resumeDeliveryAfterRefresh()
        let retried = try #require(inbox.claim(windowID: window, isReady: true))
        #expect(retried == request)
        coordinator.start(request: retried, initialContext: context,
            services: AppPushNavigationServices(resolveGroup: { _ in group }, refresh: { _ in }),
            currentContext: { context }, activate: { _ in context }, complete: { result, message in
                #expect(result == context && message == nil)
                completions += 1
                inbox.complete(requestID: request.id, windowID: window)
                completed.increment()
            })
        try await completed.wait()
        #expect(completions == 1 && inbox.pendingCount == 0)
        #expect(inbox.claim(windowID: window, isReady: true) == nil)
    }

    @Test func successfulBackgroundRefreshCannotResumeAFailedEditorCheckpoint() throws {
        let inbox = AppPushInbox(), window = UUID()
        let request = try #require(inbox.enqueue(groupID: "group-a"))
        #expect(inbox.claim(windowID: window, isReady: true) == request)
        inbox.release(windowID: window, pauseDelivery: true)

        inbox.resumeDeliveryAfterRefresh()
        #expect(inbox.deliveryPaused && inbox.pendingCount == 1)
        #expect(inbox.claim(windowID: UUID(), isReady: true) == nil)

        inbox.resumeDelivery()
        #expect(inbox.claim(windowID: window, isReady: true) == request)
    }

    @Test func transientResolutionCanBeDeferredBeforeAnyActivation() async throws {
        let coordinator = AppPushNavigationCoordinator(), deferred = TestEventCounter()
        let request = try #require(AppPushInbox().enqueue(groupID: "group-a"))
        let context = MovieRatingWriteContext(groupId: "origin", activationID: UUID())
        var activations = 0, refreshes = 0, completions = 0
        defer { coordinator.cancel() }
        coordinator.start(request: request, initialContext: context,
            services: AppPushNavigationServices(resolveGroup: { _ in
                throw AppPushNavigationError.temporarilyUnavailable
            }, refresh: { _ in refreshes += 1 }, onFailure: { _ in
                deferred.increment()
                return true
            }), currentContext: { context }, activate: { _ in activations += 1; return context },
            complete: { _, _ in completions += 1 })
        try await deferred.wait()
        #expect(activations == 0 && refreshes == 0 && completions == 0)
    }
}
