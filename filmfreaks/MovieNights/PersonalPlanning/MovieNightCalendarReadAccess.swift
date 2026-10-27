import Foundation

/// Reading an already available group is distinct from a group write permit.
/// A transient service failure never proves that cached membership was revoked.
@MainActor
enum MovieNightCalendarReadAccess {
    static func permits(_ result: GroupDiscoveryResult, groupID: String) -> Bool {
        guard result.isCurrent else { return false }
        if result.account == .noAccount || result.account == .restricted { return false }
        if let problem = result.problem(for: groupID),
           problem.kind == .permissionDenied || problem.kind == .missing { return false }
        // Legacy public groups have no zone-discovery entry. Their absence in
        // a successful zone inventory is not evidence of their removal.
        if result.entry(for: groupID)?.availability == .unavailable { return false }
        if UUID(uuidString: groupID) != nil, result.availability(for: groupID) == .unavailable { return false }
        return true
    }

    static func hasValidRoute(groupID: String, groups: CloudKitGroupStore) -> Bool {
        guard groupID == groupID.trimmingCharacters(in: .whitespacesAndNewlines), !groupID.isEmpty else { return false }
        if let route = GroupContextStore.context(forGroupId: groupID, defaults: groups.defaults) {
            return GroupDiscoveryValidation.isValid(route)
        }
        // No fallback from an unresolved modern UUID to the public schema.
        return UUID(uuidString: groupID) == nil
    }
}
