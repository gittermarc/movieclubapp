import Foundation

/// A successful fresh read authorizes one operation only within the same discovery lifetime.
struct GroupAccessAdmission {
    let context: GroupContext
    let ticket: GroupDiscoveryTicket
}

extension CloudKitGroupStore {
    /// Discovery and persisted contexts are routing hints. Cloud actions still read the account
    /// and exact group root before touching a zone, share or local routing metadata.
    func verifyAccessibleGroupForAction(_ group: GroupContext) async throws -> GroupAccessAdmission {
        let ticket = discoveryTicket
        let verified = try await readAccessibleGroup(group, ticket: ticket)
        return GroupAccessAdmission(context: verified, ticket: ticket)
    }

    func readAccessibleGroup(_ candidate: GroupContext,
                             ticket: GroupDiscoveryTicket) async throws -> GroupContext {
        try requireCurrentGroupAccess(ticket)
        guard GroupDiscoveryValidation.isValid(candidate) else {
            throw GroupDiscoveryFailure(kind: .missing, message: "Die Gruppe besitzt keinen gültigen Cloud-Kontext.")
        }

        let account: GroupDiscoveryAccount
        do {
            account = try await discoveryReader.accountStatus()
        } catch {
            try requireCurrentGroupAccess(ticket)
            throw error
        }
        try requireCurrentGroupAccess(ticket)
        try requireAvailableGroupAccount(account)

        let root: GroupContext
        do {
            root = try await discoveryReader.root(
                in: GroupDiscoveryZone(zoneName: candidate.zoneName, ownerName: candidate.ownerName),
                scope: candidate.scope
            )
        } catch {
            try requireCurrentGroupAccess(ticket)
            throw error
        }
        try requireCurrentGroupAccess(ticket)
        guard root.id == candidate.id, root.scope == candidate.scope,
              root.zoneName == candidate.zoneName, root.ownerName == candidate.ownerName,
              GroupDiscoveryValidation.isValid(root) else {
            throw GroupDiscoveryFailure(kind: .missing, message: "Die Gruppe ist unter diesem Cloud-Kontext nicht verfügbar.")
        }
        return root
    }

    func requireCurrentGroupAccess(_ ticket: GroupDiscoveryTicket) throws {
        try Task.checkCancellation()
        guard isCurrent(ticket) else {
            throw GroupDiscoveryFailure(kind: .superseded, message: "Der iCloud- oder Gruppenkontext hat sich geändert. Bitte versuche es erneut.")
        }
    }

    /// A failed old CloudKit request has no more authority than a successful old one.
    func withCurrentGroupAccess<Value>(ticket: GroupDiscoveryTicket,
                                      operation: @MainActor () async throws -> Value) async throws -> Value {
        try requireCurrentGroupAccess(ticket)
        do {
            let value = try await operation()
            try requireCurrentGroupAccess(ticket)
            return value
        } catch {
            try requireCurrentGroupAccess(ticket)
            throw error
        }
    }

    func requireAvailableGroupAccount(_ account: GroupDiscoveryAccount) throws {
        switch account {
        case .available:
            return
        case .noAccount:
            throw GroupDiscoveryFailure(kind: .account, message: "Du bist nicht bei iCloud angemeldet.")
        case .restricted:
            throw GroupDiscoveryFailure(kind: .permissionDenied, message: "iCloud ist auf diesem Gerät eingeschränkt.")
        case .notChecked, .couldNotDetermine, .temporarilyUnavailable:
            throw GroupDiscoveryFailure(kind: .temporary, message: "Der iCloud-Zugang konnte gerade nicht geprüft werden. Bitte versuche es erneut.")
        }
    }
}
