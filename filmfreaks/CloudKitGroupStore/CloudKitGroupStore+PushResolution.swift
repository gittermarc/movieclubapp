import Foundation
import CloudKit

extension CloudKitGroupStore {
    /// Read-only admission. A cached or discovered context supplies routing, never permission.
    /// The exact root is freshly read before navigation; no public fallback or silent joining.
    func resolveAccessiblePushGroup(_ groupID: String) async throws -> GroupContext {
        guard !groupID.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw AppPushNavigationError.unknownGroup
        }
        do {
            let candidate: GroupContext
            let ticket: GroupDiscoveryTicket
            if let known = GroupContextStore.context(forGroupId: groupID, defaults: defaults),
               GroupDiscoveryValidation.isValid(known) {
                candidate = known
                ticket = discoveryTicket
            } else {
                let lookupTicket = discoveryTicket
                let result = await readDiscovery(ticket: lookupTicket)
                try requireCurrentGroupAccess(result.ticket)
                guard result.isCurrent else { throw AppPushNavigationError.temporarilyUnavailable }
                if let problem = result.accountProblem { throw problem }
                try requireAvailableGroupAccount(result.account)
                if let problem = result.problem(for: groupID),
                   problem.kind == .missing || problem.kind == .permissionDenied {
                    throw problem
                }

                if let entry = result.entry(for: groupID) {
                    guard entry.availability != .unavailable else {
                        if entry.problem?.kind == .permissionDenied {
                            throw AppPushNavigationError.noPermission
                        }
                        throw AppPushNavigationError.unknownGroup
                    }
                    candidate = entry.context
                } else {
                    guard result.owned.isComplete, result.shared.isComplete else {
                        throw AppPushNavigationError.temporarilyUnavailable
                    }
                    throw AppPushNavigationError.unknownGroup
                }
                ticket = result.ticket
            }
            let verified = try await readAccessibleGroup(candidate, ticket: ticket)
            try requireCurrentGroupAccess(ticket)
            return verified
        } catch let error as AppPushNavigationError {
            throw error
        } catch let error as GroupDiscoveryFailure {
            switch error.kind {
            case .permissionDenied, .account:
                throw AppPushNavigationError.noPermission
            case .missing:
                throw AppPushNavigationError.unknownGroup
            case .temporary, .other, .superseded:
                throw AppPushNavigationError.temporarilyUnavailable
            }
        } catch let error as CKError {
            switch error.code {
            case .permissionFailure, .notAuthenticated:
                throw AppPushNavigationError.noPermission
            case .unknownItem, .zoneNotFound, .userDeletedZone:
                throw AppPushNavigationError.unknownGroup
            default:
                throw AppPushNavigationError.temporarilyUnavailable
            }
        } catch {
            throw AppPushNavigationError.temporarilyUnavailable
        }
    }
}
