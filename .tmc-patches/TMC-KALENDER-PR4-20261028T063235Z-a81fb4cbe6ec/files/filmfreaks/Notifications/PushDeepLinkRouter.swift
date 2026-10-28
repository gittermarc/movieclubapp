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

@MainActor
enum PushDeepLinkRouter {

    struct DeepLink: Equatable {
        let groupId: String
        let kind: String?
        let openActivity: Bool
        let movieID: UUID?
        let eventID: UUID?
        let reviewerID: UUID?
    }

    static func route(userInfo: [AnyHashable: Any]) {
        route(userInfo: userInfo, inbox: .shared)
    }

    static func route(userInfo: [AnyHashable: Any], inbox: AppPushInbox) {
        guard let link = parse(userInfo: userInfo) else { return }
        guard let request = inbox.enqueue(groupID: link.groupId, kind: link.kind,
            movieID: link.movieID, eventID: link.eventID, reviewerID: link.reviewerID) else { return }
        var info: [String: Any] = ["requestID": request.id, "groupId": link.groupId,
                                  "kind": link.kind ?? "", "openActivity": link.openActivity]
        if let id = link.movieID { info["movieId"] = id.uuidString }
        if let id = link.eventID { info["eventId"] = id.uuidString }
        if let id = link.reviewerID { info["reviewerId"] = id.uuidString }
        NotificationCenter.default.post(
            name: .pushDeepLinkRequested,
            object: nil,
            userInfo: info
        )
    }

    static func parse(userInfo: [AnyHashable: Any]) -> DeepLink? {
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
