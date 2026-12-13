#if DEBUG
import Foundation
import UserNotifications

/// Payloads pass through the production parser into this fixture's local inbox.
/// The shell still owns claims, readiness, group activation and editor handoff.
extension AppShellUITestFixture {
    func enqueueEditorPush() {
        guard AppShellUITestConfiguration.usesReminderHandoff else { enqueuePush(); return }
        // In the held case the disk callback delivers the second response.
        deliverAcceptedReminder(duplicate: !AppShellUITestConfiguration.holdsReminderCheckpoint)
    }

    /// Simulate delegate delivery with the same envelope the system accepted.
    /// No fallback to a generic event route if the request was never accepted.
    func deliverAcceptedReminder(duplicate: Bool) {
        guard let request = personalReminders?.client.lastAccepted else {
            continuationPreparationError = "Kein angenommener Reminderauftrag in der Testsitzung."
            return
        }
        do {
            let envelope = try MovieNightNotificationCodec.encode(request, now: AppShellUITestClubData.now)
            try personalReminders?.client.advanceToFireDate(of: request)
            for _ in 0..<(duplicate ? 2 : 1) {
                PushDeepLinkRouter.routeResponse(requestID: envelope.identifier, userInfo: envelope.content.userInfo,
                    actionIdentifier: UNNotificationDefaultActionIdentifier, inbox: pushInbox)
                pushEnqueueCount += 1
            }
        } catch { continuationPreparationError = error.localizedDescription }
    }

    func enqueuePush() {
        PushDeepLinkRouter.route(userInfo: pushPayload, inbox: pushInbox)
        pushEnqueueCount += 1
    }

    var pushPayload: [AnyHashable: Any] {
        var payload: [AnyHashable: Any] = ["groupId": pushGroupID, "kind": "movieNight"]
        switch AppShellUITestConfiguration.pushScenario {
        case "movie":
            payload["kind"] = "movie"
            payload["movieId"] = Self.movieID.uuidString
        case "rating":
            payload["kind"] = "rating"
            payload["movieId"] = Self.ratedMovieID.uuidString
            payload["reviewerId"] = Self.members[1].id.uuidString
        case "backlog-rating":
            payload["kind"] = "rating"
            payload["movieId"] = Self.backlogID.uuidString
        case "event":
            payload["kind"] = "movieNightActivity"
            payload["eventId"] = AppShellUITestClubData.nextNightID.uuidString
        case "missing-id":
            payload["kind"] = "rating"
        case "invalid-id":
            payload["kind"] = "movie"
            payload["movieId"] = "invalid-movie-id"
            payload["eventId"] = 13
            payload["reviewerId"] = "invalid-reviewer-id"
        case "removed-movie":
            payload["kind"] = "movie"
            payload["movieId"] = "DEADBEEF-0000-4000-8000-000000000001"
        case "removed-event":
            payload["kind"] = "movieNightActivity"
            payload["eventId"] = "DEADBEEF-0000-4000-8000-000000000002"
        default: break
        }
        return payload
    }

    private var pushGroupID: String {
        switch AppShellUITestConfiguration.pushGroup {
        case "other": return movieStore.currentGroupId == Self.groupA ? Self.groupB : Self.groupA
        case "unknown": return "C7EDB4BA-2015-405F-B0D0-DBD5502E1314"
        case "denied": return "A393C2F7-2508-4197-B8E8-CB82ABF8DB54"
        default: return movieStore.currentGroupId ?? Self.groupA
        }
    }

    var pushServices: AppPushNavigationServices {
        AppPushNavigationServices(resolveGroup: { [weak self] groupID in
            if groupID == "A393C2F7-2508-4197-B8E8-CB82ABF8DB54" {
                throw AppPushNavigationError.noPermission
            }
            guard let context = GroupContextStore.context(forGroupId: groupID) else {
                throw AppPushNavigationError.unknownGroup
            }
            if AppShellUITestConfiguration.appRefreshScenario != nil, let self {
                return try await self.groupStore.readAccessibleGroup(context, ticket: self.groupStore.discoveryTicket)
            }
            return context
        }, refresh: { [weak self] context in
            guard let self else { return }
            self.pushRefreshCount += 1
            if self.holdsPushRefresh {
                await withCheckedContinuation { self.pushRefreshWaiters.append($0) }
            }
            if AppShellUITestConfiguration.appRefreshScenario != nil {
                let result = await self.requestRefresh(.push, context: context)
                guard result.isSuccessful else {
                    throw result.problem ?? GroupDiscoveryFailure(kind: .temporary,
                        message: "Die isolierte Push-Aktualisierung ist noch nicht abgeschlossen.")
                }
                guard self.movieStore.ratingWriteContext == context, let groupID = context.groupId,
                      let group = GroupContextStore.context(forGroupId: groupID, defaults: self.groupStore.defaults) else {
                    throw CancellationError()
                }
                _ = try await self.groupStore.readAccessibleGroup(group, ticket: self.groupStore.discoveryTicket)
            }
        })
    }

    func releasePushRefresh() {
        holdsPushRefresh = false
        let waiters = pushRefreshWaiters
        pushRefreshWaiters.removeAll()
        for waiter in waiters { waiter.resume() }
    }

    func reportDetailInstance(_ token: UUID, isVisible: Bool) {
        if isVisible { detailInstances.insert(token) }
        else { detailInstances.remove(token) }
        detailPeakCount = max(detailPeakCount, detailInstances.count)
    }
}
#endif
