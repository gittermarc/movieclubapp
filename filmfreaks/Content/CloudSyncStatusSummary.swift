import Foundation

/// MovieStore already includes rating mutations in its pending/error totals.
/// Add only the independent member queue here, so every mutation is counted once.
nonisolated struct CloudSyncStatusSummary: Equatable, Sendable {
    let isSyncing: Bool
    let pendingChangesCount: Int
    let lastError: String?
    let lastSyncAt: Date?

    static func make(
        isMovieSyncing: Bool,
        moviePendingCount: Int,
        movieError: String?,
        movieLastSyncAt: Date?,
        isMemberSyncing: Bool,
        memberPendingCount: Int,
        memberError: String?,
        memberLastSyncAt: Date?
    ) -> CloudSyncStatusSummary {
        var errors: [String] = []
        for error in [movieError, memberError] {
            guard let message = error?.trimmingCharacters(in: .whitespacesAndNewlines),
                  !message.isEmpty, !errors.contains(message) else { continue }
            errors.append(message)
        }
        return CloudSyncStatusSummary(
            isSyncing: isMovieSyncing || isMemberSyncing,
            pendingChangesCount: max(0, moviePendingCount) + max(0, memberPendingCount),
            lastError: errors.isEmpty ? nil : errors.joined(separator: "\n"),
            lastSyncAt: [movieLastSyncAt, memberLastSyncAt].compactMap { $0 }.max()
        )
    }
}
