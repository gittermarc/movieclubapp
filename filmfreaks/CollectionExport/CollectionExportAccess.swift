import Foundation

/// Read the published discovery only. A successful local decision has no ticket.
@MainActor
enum CollectionExportAccess {
    static func check(
        groupID: String?, groups: CloudKitGroupStore?
    ) -> Result<GroupDiscoveryTicket?, CollectionExportFailure> {
        guard let groupID else { return .success(nil) }
        guard CloudKitRouting.normalizedGroupId(groupID) == groupID else {
            return .failure(.invalidGroup)
        }
        guard let groups else { return .failure(.unverifiedGroup) }
        return check(groupID: groupID, groups: groups, result: groups.discovery)
    }

    /// Also used with the incoming discovery in willSet. Never consult the old
    /// published result when deciding whether the original target lost access.
    static func check(
        groupID: String, groups: CloudKitGroupStore, result: GroupDiscoveryResult
    ) -> Result<GroupDiscoveryTicket?, CollectionExportFailure> {
        guard result.isCurrent, groups.isCurrent(result.ticket) else { return .failure(.staleDiscovery) }
        guard result.phase != .notLoaded, result.phase != .loading else { return .failure(.unverifiedGroup) }
        guard result.account == .available, result.accountProblem == nil else {
            return .failure(.accountUnavailable)
        }
        if let failure = routingFailure(groupID: groupID, result: result, defaults: groups.defaults) {
            return .failure(failure)
        }
        return .success(result.ticket)
    }

    private static func routingFailure(
        groupID: String, result: GroupDiscoveryResult, defaults: UserDefaults
    ) -> CollectionExportFailure? {
        // A single lookup by ID could hide a second scope or a root error without a cached row.
        let target = RatingDraftKey.canonicalGroupId(groupID)
        var match: GroupDiscoveryEntry?
        var rootProblem: GroupDiscoveryFailure?
        guard result.owned.scope == .private, result.shared.scope == .shared else {
            return .conflictingRoutes
        }
        for scope in [result.owned, result.shared] {
            for entry in scope.entries where RatingDraftKey.canonicalGroupId(entry.context.id) == target {
                guard match == nil, entry.context.id == groupID, entry.context.scope == scope.scope,
                      GroupDiscoveryValidation.isValid(entry.context) else { return .conflictingRoutes }
                match = entry
            }
            for (id, failure) in scope.rootProblems where RatingDraftKey.canonicalGroupId(id) == target {
                guard rootProblem == nil, id == groupID else { return .conflictingRoutes }
                rootProblem = failure
            }
        }

        if match?.availability == .unavailable { return .accessDenied }
        for problem in [rootProblem, match?.problem] {
            if problem?.kind == .permissionDenied || problem?.kind == .missing { return .accessDenied }
        }
        if match?.availability == .lastKnown { return .lastKnown }
        if rootProblem != nil || match?.problem != nil {
            return match == nil ? .unverifiedGroup : .conflictingRoutes
        }
        guard result.phase == .loaded || result.phase == .partial else { return .unverifiedGroup }

        // Even undecodable zone metadata must prevent a fallback to the public database.
        let routes = GroupContextStore.loadDict(defaults: defaults)
        if routes.keys.contains(where: { $0 != groupID && RatingDraftKey.canonicalGroupId($0) == target }) {
            return .conflictingRoutes
        }
        if let match {
            guard match.availability == .verified,
                  GroupContextStore.context(forGroupId: groupID, defaults: defaults) == match.context else {
                return .conflictingRoutes
            }
            return nil
        }
        guard routes[groupID] == nil else { return .conflictingRoutes }
        // An unrelated confirmed missing root is a completed negative result.
        guard !CloudKitRouting.requiresGroupContext(for: groupID),
              result.phase == .loaded, result.owned.isComplete, result.shared.isComplete,
              result.problems.isEmpty,
              result.owned.rootProblems.values.allSatisfy({ $0.kind == .missing }),
              result.shared.rootProblems.values.allSatisfy({ $0.kind == .missing }) else {
            return .unverifiedGroup
        }
        return nil
    }
}
