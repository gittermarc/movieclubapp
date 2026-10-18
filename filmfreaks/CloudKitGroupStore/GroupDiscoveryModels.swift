import Foundation

nonisolated enum GroupDiscoveryAccount: Equatable, Sendable {
    case notChecked, available, couldNotDetermine, temporarilyUnavailable, noAccount, restricted
}

nonisolated enum GroupDiscoveryPhase: Equatable, Sendable {
    case notLoaded, loading, loaded, partial, failed
}

nonisolated enum GroupDiscoveryAvailability: Equatable, Sendable {
    case verified, lastKnown, unavailable
}

nonisolated struct GroupDiscoveryFailure: Error, LocalizedError, Equatable, Sendable {
    enum Kind: Equatable, Sendable {
        case temporary, permissionDenied, missing, account, other, superseded
    }

    let kind: Kind
    let message: String
    var retryAfter: TimeInterval? = nil
    var errorDescription: String? { message }
}

nonisolated struct GroupDiscoveryTicket: Equatable, Sendable {
    let requestID: UUID
    let runtimeID: UUID
    let contextRevision: UUID
}

struct GroupDiscoveryEntry: Identifiable, Equatable {
    var id: String { context.id }
    let context: GroupContext
    let availability: GroupDiscoveryAvailability
    var problem: GroupDiscoveryFailure? = nil
}

struct GroupDiscoveryScopeResult: Equatable {
    let scope: GroupScope
    var entries: [GroupDiscoveryEntry] = []
    var problems: [GroupDiscoveryFailure] = []
    var rootProblems: [String: GroupDiscoveryFailure] = [:]
    var isComplete = false

    var verifiedContexts: [GroupContext] {
        entries.filter { $0.availability == .verified }.map(\.context)
    }
}

struct GroupDiscoveryResult: Equatable {
    var ticket: GroupDiscoveryTicket
    var phase: GroupDiscoveryPhase = .notLoaded
    var account: GroupDiscoveryAccount = .notChecked
    var owned = GroupDiscoveryScopeResult(scope: .private)
    var shared = GroupDiscoveryScopeResult(scope: .shared)
    var accountProblem: GroupDiscoveryFailure? = nil
    var isCurrent = true

    var entries: [GroupDiscoveryEntry] { owned.entries + shared.entries }
    var problems: [GroupDiscoveryFailure] {
        [accountProblem].compactMap { $0 } + owned.problems + shared.problems
    }
    var isConfirmedEmpty: Bool {
        isCurrent && phase == .loaded && owned.isComplete && shared.isComplete &&
        owned.verifiedContexts.isEmpty && shared.verifiedContexts.isEmpty
    }
    func entry(for groupID: String) -> GroupDiscoveryEntry? {
        entries.first { $0.context.id == groupID }
    }
    func availability(for groupID: String) -> GroupDiscoveryAvailability? {
        if let entry = entry(for: groupID) { return entry.availability }
        if let problem = problem(for: groupID), problem.kind == .missing || problem.kind == .permissionDenied {
            return .unavailable
        }
        if isCurrent, phase == .loaded, owned.isComplete, shared.isComplete { return .unavailable }
        return nil
    }
    func problem(for groupID: String) -> GroupDiscoveryFailure? {
        entry(for: groupID)?.problem ?? owned.rootProblems[groupID] ?? shared.rootProblems[groupID]
    }
}
