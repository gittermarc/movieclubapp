import Combine
import Foundation

/// One binding for the lifetime of the stores. A confirmed remote change
/// and permission to remove local files are separate events.
@MainActor
final class MovieFeedbackLifecycle: ObservableObject {
    let store: MovieFeedbackStore
    @Published private(set) var pending: [String: MovieFeedbackPhase] = [:]
    @Published private(set) var hasFailure = false
    @Published private(set) var busy = Set<String>()
    private weak var groups: CloudKitGroupStore?
    private var recovery: Task<Void, Never>?
    private var changedDuringRecovery = Set<String>()
    private var unrecordedEnds = Set<String>()
    private var inventoryFailed = false

    init(movies: MovieStore, users: UserStore, groups: CloudKitGroupStore, disk: MovieFeedbackDisk) {
        self.store = MovieFeedbackStore(movies: movies, users: users, disk: disk)
        self.groups = groups
        groups.movieFeedback = self
        startRecovery()
    }

    private func startRecovery() {
        changedDuringRecovery = busy
        recovery = Task { @MainActor [weak self, disk = store.disk] in
            let result = try? await disk.recoverRemovals()
            guard let self else { return }
            defer { self.recovery = nil }
            guard let result else {
                self.inventoryFailed = true
                self.hasFailure = true
                return
            }
            self.inventoryFailed = result.inventoryFailed
            let protected = self.changedDuringRecovery.union(self.unrecordedEnds)
            var next = result.pending.filter { !protected.contains($0.key) }
            for id in protected { next[id] = self.pending[id] }
            if !result.failed {
                for (id, phase) in self.pending where phase == .prepared && next[id] == nil {
                    self.store.accessChanged(groupID: id)
                }
            }
            self.pending = next
            if self.changedDuringRecovery.isEmpty {
                self.hasFailure = result.failed || !self.unrecordedEnds.isEmpty
            } else if result.failed {
                self.hasFailure = true
            }
        }
    }

    func recover() async {
        if recovery == nil { startRecovery() }
        await recovery?.value
    }

    private func begin(_ id: String) -> Bool {
        guard !busy.contains(id) else { return false }
        if recovery != nil { changedDuringRecovery.insert(id) }
        busy.insert(id)
        return true
    }

    func prepare(groupID: String) async throws -> Bool {
        guard let id = MovieFeedbackScope.canonical(groupID),
              pending[id] == nil, begin(id) else { throw MovieFeedbackError.blocked }
        store.accessChanged(groupID: id, suspended: true)
        do {
            let reserved = try await store.disk.reserve(id)
            if !reserved { busy.remove(id) }
            return reserved
        } catch {
            busy.remove(id)
            hasFailure = true
            store.accessChanged(groupID: id)
            throw error
        }
    }

    func cancel(groupID: String) async {
        guard let id = MovieFeedbackScope.canonical(groupID), busy.contains(id) else { return }
        defer { busy.remove(id) }
        do {
            try await store.disk.cancelReservation(id)
            store.accessChanged(groupID: id)
        } catch {
            pending[id] = .prepared
            hasFailure = true
        }
    }

    func confirm(groupID: String) async {
        guard let id = MovieFeedbackScope.canonical(groupID), busy.contains(id) else { return }
        defer { busy.remove(id) }
        pending[id] = .ended
        do {
            try await store.disk.confirmEnd(id)
        } catch {
            // Even a failed promotion has a durable, closed reservation.
            unrecordedEnds.insert(id)
            hasFailure = true
        }
    }

    @discardableResult
    func authorizeCleanup(groupID: String) async -> Bool {
        guard let id = MovieFeedbackScope.canonical(groupID),
              pending[id] == .ended || pending[id] == .cleaning,
              begin(id) else { return false }
        defer { busy.remove(id) }
        return await remove(id)
    }

    private func remove(_ id: String) async -> Bool {
        do {
            if unrecordedEnds.contains(id) {
                try await store.disk.confirmEnd(id)
                unrecordedEnds.remove(id)
            }
            try await store.disk.clean(id)
            pending[id] = nil
            if pending.isEmpty { hasFailure = inventoryFailed }
            return true
        } catch {
            if let phase = try? await store.disk.phase(id), phase == .cleaning { pending[id] = phase }
            hasFailure = true
            return false
        }
    }

    /// Only for an interrupted reservation with an unknown remote outcome.
    /// The caller obtained explicit local approval and passed the handoff.
    func resolveInterruptedRemoval(groupID: String) async -> Bool {
        guard let id = MovieFeedbackScope.canonical(groupID), pending[id] == .prepared,
              begin(id) else { return false }
        defer { busy.remove(id) }
        pending[id] = .ended
        unrecordedEnds.insert(id)
        return await remove(id)
    }

    /// An incomplete inventory never unlocks a reservation. A fresh exact
    /// root is required. This cannot reopen an ended or purged group.
    func verifyReservation(groupID: String) async -> Bool {
        guard let id = MovieFeedbackScope.canonical(groupID), pending[id] == .prepared,
              let groups, let entry = groups.discovery.entries.first(where: {
                  MovieFeedbackScope.canonical($0.context.id) == id
              }), groups.canUseCloudActions(for: entry.context), begin(id) else { return false }
        defer { busy.remove(id) }
        do {
            let admission = try await groups.verifyAccessibleGroupForAction(entry.context)
            try groups.requireCurrentGroupAccess(admission.ticket)
            let lease = MovieFeedbackLease()
            let observation = groups.$discovery.dropFirst().sink { _ in lease.invalidate() }
            defer { observation.cancel() }
            try await store.disk.cancelReservation(id, lease: lease)
            guard groups.isCurrent(admission.ticket) else {
                try await store.disk.reserve(id)
                throw MovieFeedbackError.retired
            }
            pending[id] = nil
            store.accessChanged(groupID: id)
            if pending.isEmpty { hasFailure = inventoryFailed }
            return true
        } catch {
            hasFailure = true
            return false
        }
    }
}
