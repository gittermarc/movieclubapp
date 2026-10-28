//
//  PushDeepLinkRouter.swift
//  filmfreaks
//
//  P2.4: Deep link routing when the user taps a push notification.
//  We support two payload shapes:
//  1) Local notifications we create ourselves (userInfo contains "groupId"/"kind").
//  2) CloudKit system notifications (derive groupId/kind from subscriptionID).
//

import Foundation
import CloudKit
import UserNotifications

@MainActor
enum PushDeepLinkRouter {

    struct DeepLink: Equatable {
        let groupId: String
        let kind: String?
        let openActivity: Bool
        let movieID: UUID?
        let eventID: UUID?
        let reviewerID: UUID?
        var personalReminder: MovieNightReminderOpeningContext? = nil
    }

    static func route(userInfo: [AnyHashable: Any]) {
        route(userInfo: userInfo, inbox: .shared)
    }

    static func route(userInfo: [AnyHashable: Any], inbox: AppPushInbox) {
        route(userInfo: userInfo, requestID: nil, inbox: inbox)
    }

    /// Both OS delegate paths supply the actual request identity and action.
    /// Dismissal and unimplemented custom actions are never navigation requests.
    static func routeResponse(requestID: String, userInfo: [AnyHashable: Any],
                              actionIdentifier: String, inbox: AppPushInbox = .shared) {
        guard actionIdentifier == UNNotificationDefaultActionIdentifier else { return }
        route(userInfo: userInfo, requestID: requestID, inbox: inbox)
    }

    private static func route(userInfo: [AnyHashable: Any], requestID: String?, inbox: AppPushInbox) {
        guard let link = parse(userInfo: userInfo, requestID: requestID) else { return }
        let request: AppPushInbox.Request?
        if let reminder = link.personalReminder {
            request = inbox.enqueuePersonalReminder(reminder)
        } else {
            request = inbox.enqueue(groupID: link.groupId, kind: link.kind,
                movieID: link.movieID, eventID: link.eventID, reviewerID: link.reviewerID)
        }
        guard let request else { return }
        var info: [String: Any] = ["requestID": request.id,
                                  "kind": link.kind ?? "", "openActivity": link.openActivity]
        // Personal metadata lives only in the typed inbox request. A legacy
        // groupId notification observer must not become a parallel tap path.
        if link.personalReminder == nil { info["groupId"] = link.groupId }
        if let id = link.movieID { info["movieId"] = id.uuidString }
        if let id = link.eventID { info["eventId"] = id.uuidString }
        if let id = link.reviewerID { info["reviewerId"] = id.uuidString }
        NotificationCenter.default.post(
            name: .pushDeepLinkRequested,
            object: nil,
            userInfo: info
        )
    }

    static func parse(userInfo: [AnyHashable: Any], requestID: String? = nil) -> DeepLink? {
        // A claimed personal origin is handled before groupId. Broken, unknown
        // and future personal data never falls through into group activity.
        if MovieNightReminderNotificationAdmission.claimsPersonalOrigin(requestID: requestID, userInfo: userInfo) {
            guard let requestID,
                  let reminder = MovieNightReminderNotificationAdmission.decode(requestID: requestID, userInfo: userInfo)
            else { return nil }
            return DeepLink(groupId: reminder.payload.groupID, kind: "personalMovieNightReminder",
                openActivity: false, movieID: nil, eventID: reminder.payload.eventID,
                reviewerID: nil, personalReminder: reminder)
        }
        // 1) Our local notifications (best path).
        if let groupId = userInfo["groupId"] as? String {
            let trimmed = groupId.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else { return nil }
            let kind = (userInfo["kind"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines)
            return link(groupID: trimmed, kind: kind, userInfo: userInfo)
        }

        // 2) CloudKit system notification: derive via subscriptionID.
        guard let ck = CKNotification(fromRemoteNotificationDictionary: userInfo) else { return nil }
        guard let subscriptionID = (ck as? CKQueryNotification)?.subscriptionID ?? ck.subscriptionID else { return nil }
        guard let parsed = CloudKitActivitySubscriptionID.parse(subscriptionID) else { return nil }
        var supplied = userInfo
        if let fields = (ck as? CKQueryNotification)?.recordFields {
            for key in ["movieId", "eventId", "reviewerId"] where identifier(supplied[key]) == nil {
                supplied[key] = fields[key]
            }
        }
        return link(groupID: parsed.groupId, kind: parsed.kind.rawValue, userInfo: supplied)
    }

    private static func link(groupID: String, kind: String?, userInfo: [AnyHashable: Any]) -> DeepLink {
        DeepLink(groupId: groupID, kind: kind, openActivity: true,
                 movieID: identifier(userInfo["movieId"]), eventID: identifier(userInfo["eventId"]),
                 reviewerID: identifier(userInfo["reviewerId"]))
    }

    /// Only explicitly supplied UUID strings are targets. Subscription kinds imply no IDs.
    private static func identifier(_ value: Any?) -> UUID? {
        guard let string = value as? String else { return nil }
        return UUID(uuidString: string.trimmingCharacters(in: .whitespacesAndNewlines))
    }
}
