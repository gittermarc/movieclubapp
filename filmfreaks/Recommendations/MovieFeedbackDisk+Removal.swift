import Foundation

nonisolated struct MovieFeedbackRecovery: Sendable {
    var pending: [String: MovieFeedbackPhase] = [:]
    var inventoryFailed = false
    var failed: Bool { inventoryFailed || pending.values.contains(.cleaning) }
}

extension MovieFeedbackDisk {
    /// Persist the fence before submitting the irreversible group operation.
    /// A clean failure releases it, an interrupted process leaves it closed.
    @discardableResult
    func reserve(_ id: String) async throws -> Bool {
        try await transaction { [archive] in
            let current = try archive.phase(for: id)
            // A later validated CloudKit action must remain possible without
            // reviving an already closed local archive.
            if current == .removed { return false }
            guard current == nil else { throw MovieFeedbackError.blocked }
            try archive.record(.prepared, for: id)
            return true
        }
    }

    func cancelReservation(_ id: String, lease: MovieFeedbackLease? = nil) async throws {
        try await transaction { [archive] in
            try archive.releaseReservation(for: id, lease: lease)
        }
    }

    func confirmEnd(_ id: String) async throws {
        try await transaction { [archive] in
            let phase = try archive.phase(for: id)
            if phase == .ended { return }
            guard phase == .prepared else { throw MovieFeedbackError.blocked }
            try archive.record(.ended, for: id)
        }
    }

    func phase(_ id: String) async throws -> MovieFeedbackPhase? {
        try await transaction { [archive] in try archive.phase(for: id) }
    }

    /// Only a new handoff can move a confirmed end to the destructive phase.
    /// Persist that authorization before removing any files.
    func clean(_ id: String) async throws {
        try await transaction { [self] in
            switch try archive.phase(for: id) {
            case .ended:
                try archive.record(.cleaning, for: id)
            case .cleaning: break
            case .removed: return
            default: throw MovieFeedbackError.blocked
            }
            try finishRemoval(id)
        }
    }

    private func finishRemoval(_ id: String) throws {
        guard allowsAccess(), try archive.phase(for: id) == .cleaning else {
            throw MovieFeedbackError.blocked
        }
        try archive.removeGroup(id)
        try archive.record(.removed, for: id)
    }

    func recoverRemovals() async throws -> MovieFeedbackRecovery {
        try await transaction { [self] in
            var result = try archive.pendingRemovals()
            for (id, phase) in result.pending where phase == .cleaning {
                do {
                    try finishRemoval(id)
                    result.pending[id] = nil
                } catch {
                    // Retain the pending authorization and expose a retry.
                    continue
                }
            }
            return result
        }
    }
}
