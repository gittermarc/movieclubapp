import Foundation

extension AppPushNavigationServices {
    static func live(
        groupStore: CloudKitGroupStore,
        currentContext: @escaping @MainActor () -> MovieRatingWriteContext,
        refresh: @escaping @MainActor (MovieRatingWriteContext) async -> AppRefreshResult,
        onFailure: @escaping @MainActor (Error) -> Bool
    ) -> AppPushNavigationServices {
        let admission = AppPushRefreshAdmission(groups: groupStore, currentContext: currentContext, refresh: refresh)
        return AppPushNavigationServices(
            resolveGroup: { try await admission.resolve($0) },
            refresh: { try await admission.refresh($0) },
            isGroupResolutionCurrent: { admission.isCurrent() },
            didActivateGroup: { admission.didActivate() },
            onFailure: onFailure
        )
    }
}

/// The initial read protects activation. The shared cascade may then own newer
/// discovery requests, followed by a fresh exact-root read before navigation.
@MainActor
private final class AppPushRefreshAdmission {
    let groups: CloudKitGroupStore
    let currentContext: @MainActor () -> MovieRatingWriteContext
    let sharedRefresh: @MainActor (MovieRatingWriteContext) async -> AppRefreshResult
    var ticket: GroupDiscoveryTicket?
    var activatedContext: MovieRatingWriteContext?
    var hasCompletedRefresh = false

    init(groups: CloudKitGroupStore, currentContext: @escaping @MainActor () -> MovieRatingWriteContext,
         refresh: @escaping @MainActor (MovieRatingWriteContext) async -> AppRefreshResult) {
        self.groups = groups
        self.currentContext = currentContext
        sharedRefresh = refresh
    }

    func resolve(_ groupID: String) async throws -> GroupContext {
        let captured = groups.discoveryTicket
        let group = try await groups.resolveAccessiblePushGroup(groupID)
        try groups.requireCurrentGroupAccess(captured)
        ticket = captured
        return group
    }

    func didActivate() {
        guard let ticket else { return }
        let current = groups.discoveryTicket
        guard current.requestID == ticket.requestID, current.runtimeID == ticket.runtimeID else { return }
        self.ticket = GroupDiscoveryTicket(requestID: ticket.requestID, runtimeID: ticket.runtimeID,
                                           contextRevision: current.contextRevision)
        activatedContext = currentContext()
    }

    func isCurrent() -> Bool {
        guard let ticket, !Task.isCancelled else { return false }
        if let activatedContext, !hasCompletedRefresh {
            let current = groups.discoveryTicket
            return current.runtimeID == ticket.runtimeID && current.contextRevision == ticket.contextRevision &&
                currentContext() == activatedContext
        }
        return groups.isCurrent(ticket)
    }

    func refresh(_ context: MovieRatingWriteContext) async throws {
        guard let admission = ticket, isCurrent(), currentContext() == context else {
            throw AppPushNavigationError.temporarilyUnavailable
        }
        let result = await sharedRefresh(context)
        guard currentContext() == context, !Task.isCancelled, result.context == context,
              groups.discoveryTicket.runtimeID == admission.runtimeID else { throw CancellationError() }
        guard result.isSuccessful else {
            throw result.problem ?? GroupDiscoveryFailure(kind: .temporary,
                message: "Die Mitteilung konnte noch nicht vollständig aktualisiert werden. Bitte versuche es erneut.")
        }
        if let discovery = result.discovery {
            guard discovery.isCurrent, groups.isCurrent(discovery.ticket) else {
                throw AppPushNavigationError.temporarilyUnavailable
            }
        }
        guard let groupID = context.groupId else { throw AppPushNavigationError.unknownGroup }
        let current = groups.discoveryTicket
        let group = try await groups.resolveAccessiblePushGroup(groupID)
        guard currentContext() == context, !Task.isCancelled, group.id == groupID,
              current.runtimeID == admission.runtimeID else { throw CancellationError() }
        try groups.requireCurrentGroupAccess(current)
        ticket = current
        hasCompletedRefresh = true
    }
}
