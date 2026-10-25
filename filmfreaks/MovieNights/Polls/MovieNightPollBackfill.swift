import Foundation

/// Migration scope belongs to the actual database/zone/account namespace, not
/// a view activation, so ordinary group switches do not repeat the backfill.
@MainActor
enum MovieNightPollBackfill {
    static let version = 1
    static let accountNamespaceKey = "MovieNightPollBackfillAccountNamespaceV1"

    static func key(groupID: String, defaults: UserDefaults) -> String {
        let namespace: String
        if let saved = defaults.string(forKey: accountNamespaceKey) { namespace = saved }
        else {
            namespace = UUID().uuidString
            defaults.set(namespace, forKey: accountNamespaceKey)
        }
        var parts = [namespace, groupID]
        if let route = GroupContextStore.context(forGroupId: groupID, defaults: defaults) {
            parts += [route.scope.rawValue, route.zoneName, route.ownerName]
        } else { parts += ["public-legacy"] }
        return parts.map { Data($0.utf8).base64EncodedString() }.joined(separator: ".")
    }
}
