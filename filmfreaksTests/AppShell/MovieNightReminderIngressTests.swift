import Foundation
import Testing
import UserNotifications
@testable import filmfreaks

@MainActor
struct MovieNightReminderIngressTests {
    @Test func warmAndColdDeliveryShareOneClaimEvenAfterCompletion() throws {
        let payload = try payload()
        let inbox = AppPushInbox(), first = UUID(), second = UUID()
        let info = try userInfo(payload)
        open(payload, info: info, inbox: inbox)
        open(payload, info: info, inbox: inbox)
        #expect(inbox.pendingCount == 1)
        #expect(inbox.claim(windowID: first, isReady: false) == nil)
        #expect(inbox.claim(windowID: second, isReady: false) == nil)
        let claim = try #require(inbox.claim(windowID: first, isReady: true))
        #expect(claim.personalReminder?.payload == payload)
        #expect(claim.reviewerID == nil)
        #expect(claim.eventID == payload.eventID)
        #expect(inbox.claim(windowID: second, isReady: true) == nil)
        inbox.complete(requestID: claim.id, windowID: first)
        open(payload, info: info, inbox: inbox)
        #expect(inbox.pendingCount == 0)
    }

    @Test func closingWindowReturnsSamePersonalWorkWithoutDuplicateNavigation() throws {
        let payload = try payload(), inbox = AppPushInbox(), closing = UUID(), remaining = UUID()
        open(payload, info: try userInfo(payload), inbox: inbox)
        let original = try #require(inbox.claim(windowID: closing, isReady: true))
        inbox.release(windowID: closing)
        open(payload, info: try userInfo(payload), inbox: inbox)
        #expect(inbox.claim(windowID: remaining, isReady: true) == original)
        #expect(inbox.pendingCount == 1)
    }

    @Test func explicitRetryGetsNewRightsAndNextOrdinaryPushIsNeverPaused() throws {
        let payload = try payload(), inbox = AppPushInbox(), window = UUID()
        open(payload, info: try userInfo(payload), inbox: inbox)
        let original = try #require(inbox.claim(windowID: window, isReady: true))
        inbox.complete(requestID: original.id, windowID: window)
        let ordinary = try #require(inbox.enqueue(groupID: "other-group", kind: "movieNightActivity"))
        let retry = inbox.retryPersonalReminder(try #require(original.personalReminder))
        #expect(retry.id != original.id)
        #expect(retry.personalReminder == original.personalReminder)
        #expect(!inbox.deliveryPaused)
        #expect(inbox.claim(windowID: window, isReady: true) == ordinary)
        inbox.complete(requestID: ordinary.id, windowID: window)
        #expect(inbox.claim(windowID: window, isReady: true) == retry)
    }

    @Test func newerGenerationAndChoiceAreSeparateDeliveriesDespiteStableRequestID() throws {
        let first = try payload(), inbox = AppPushInbox()
        let nextGeneration = MovieNightReminderPayload(groupID: first.groupID, eventID: first.eventID,
            recipientID: first.recipientID, choiceID: first.choiceID,
            scheduleGeneration: first.scheduleGeneration + 1, term: first.term)
        let nextChoice = MovieNightReminderPayload(groupID: first.groupID, eventID: first.eventID,
            recipientID: first.recipientID, choiceID: UUID(), scheduleGeneration: first.scheduleGeneration + 2,
            term: first.term)
        #expect(first.requestID == nextGeneration.requestID && first.requestID == nextChoice.requestID)
        for value in [first, nextGeneration, nextChoice] {
            open(value, info: try userInfo(value), inbox: inbox)
            open(value, info: try userInfo(value), inbox: inbox)
        }
        #expect(inbox.pendingCount == 3)
    }

    @Test func dismissAndCustomActionsNeverOpenPersonalOrOrdinaryNotifications() throws {
        let payload = try payload(), inbox = AppPushInbox()
        for action in [UNNotificationDismissActionIdentifier, "custom-unimplemented-action"] {
            PushDeepLinkRouter.routeResponse(requestID: payload.requestID, userInfo: try userInfo(payload),
                actionIdentifier: action, inbox: inbox)
            PushDeepLinkRouter.routeResponse(requestID: "ff.act.example", userInfo: ["groupId": "a"],
                actionIdentifier: action, inbox: inbox)
        }
        #expect(inbox.pendingCount == 0)
    }

    @Test func unknownVersionsCorruptionAndContradictionsHaveNoGenericFallback() throws {
        let payload = try payload(), inbox = AppPushInbox()
        let info = try userInfo(payload)
        var future = payload
        future.schemaVersion = 2
        let candidates: [[AnyHashable: Any]] = [
            [MovieNightNotificationCodec.payloadKey: Data("broken".utf8), "groupId": payload.groupID],
            [MovieNightNotificationCodec.payloadKey: try JSONEncoder().encode(future), "groupId": payload.groupID],
            ["tmc.personalNightReminder.payload.v2": try JSONEncoder().encode(payload), "groupId": payload.groupID],
            [MovieNightNotificationCodec.payloadKey: try JSONEncoder().encode(payload), "groupId": "another-group"],
            ["kind": "personalMovieNightReminder", "groupId": payload.groupID],
            ["kind": "movieNightReminder.v2", "groupId": payload.groupID]
        ]
        for candidate in candidates {
            open(payload, info: candidate, inbox: inbox)
            #expect(PushDeepLinkRouter.parse(userInfo: candidate) == nil)
        }
        PushDeepLinkRouter.routeResponse(requestID:
            "de.marcfechner.the-movie-club.personal-night-reminder.v2.unknown",
            userInfo: ["groupId": payload.groupID], actionIdentifier: UNNotificationDefaultActionIdentifier, inbox: inbox)
        PushDeepLinkRouter.routeResponse(requestID: "ff.act.spoof", userInfo: info,
            actionIdentifier: UNNotificationDefaultActionIdentifier, inbox: inbox)
        PushDeepLinkRouter.route(userInfo: info, inbox: inbox)
        #expect(inbox.pendingCount == 0)
    }

    @Test func foregroundAdmissionRequiresInstalledExactPersonalVerification() throws {
        let payload = try payload(), info = try userInfo(payload)
        let admission = MovieNightReminderNotificationAdmission()
        #expect(!admission.shouldPresent(requestID: payload.requestID, userInfo: info, title: "Filmabend", body: ""))
        #expect(admission.shouldPresent(requestID: "ff.act.a", userInfo: ["groupId": "other"], title: "", body: ""))
        var examined: [MovieNightReminderOpeningContext] = []
        admission.permitsForeground = { context, title, body in
            examined.append(context)
            return context.payload == payload && title == "Filmabend" && body == "verified labels"
        }
        #expect(admission.shouldPresent(requestID: payload.requestID, userInfo: info,
            title: "Filmabend", body: "verified labels"))
        #expect(examined.count == 1 && examined.first?.requestID == payload.requestID)
        #expect(!admission.shouldPresent(requestID: payload.requestID, userInfo: info,
            title: "misleading title", body: "verified labels"))
        #expect(!admission.shouldPresent(requestID: payload.requestID, userInfo: info,
            title: "Filmabend", body: "misleading profile/group"))
        var changed = info
        changed["reviewerId"] = payload.recipientID.uuidString
        #expect(!admission.shouldPresent(requestID: payload.requestID, userInfo: changed, title: "Filmabend", body: ""))
        #expect(examined.count == 3)
        admission.permitsForeground = { _, _, _ in false }
        #expect(!admission.shouldPresent(requestID: payload.requestID, userInfo: info, title: "Filmabend", body: ""))
    }

    private func payload() throws -> MovieNightReminderPayload {
        let event = MovieNightReminderPlannerTestSupport.event()
        return MovieNightReminderPayload(groupID: event.groupId, eventID: event.id,
            recipientID: MovieNightReminderPlannerTestSupport.member, choiceID: UUID(),
            scheduleGeneration: 1, term: try event.termIdentity())
    }

    private func userInfo(_ payload: MovieNightReminderPayload) throws -> [AnyHashable: Any] {
        [MovieNightNotificationCodec.payloadKey: try JSONEncoder().encode(payload)]
    }

    private func open(_ payload: MovieNightReminderPayload, info: [AnyHashable: Any], inbox: AppPushInbox) {
        PushDeepLinkRouter.routeResponse(requestID: payload.requestID, userInfo: info,
            actionIdentifier: UNNotificationDefaultActionIdentifier, inbox: inbox)
    }
}
