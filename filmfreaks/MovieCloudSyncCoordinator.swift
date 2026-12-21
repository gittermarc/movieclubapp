import Foundation

/// The queue uses the same batch contract in production and in deterministic tests.
@MainActor
protocol MovieCloudBatchWriting {
    func modifyBatch(saveItems: [(Movie, Bool)], deleteIDs: [UUID], groupIdForDeletes: String?) async throws
}

extension CloudKitMovieStore: MovieCloudBatchWriting {}

/// Durable writes retain the group and activation which accepted the intention.
/// In particular, a delete never asks the currently selected group for its route.
@MainActor
final class MovieCloudSyncCoordinator {
    private struct Key: Hashable {
        let group: String
        let movieID: UUID
    }
    private struct Pending {
        let entry: MovieCloudDirtyJournalEntry
        let context: MovieRatingWriteContext
    }
    private struct BatchKey: Hashable {
        let group: String
        let activationID: UUID
    }

    private let cloudStore: any MovieCloudBatchWriting
    private let contextProvider: () -> MovieRatingWriteContext
    private let beginSync: () -> Void
    private let endSync: () -> Void
    private let networkIsAvailable: () -> Bool
    private let groupIsWritable: (String?) -> Bool
    private let pendingCountDidChange: (Int, String?) -> Void
    private let batchDidSucceed: (String?) -> Void
    private let batchDidFail: (Error, String?) -> Void
    private let dirtyJournal: MovieCloudDirtyJournal
    private let debounceNanoseconds: UInt64
    private let waitForDebounce: (UInt64) async throws -> Void
    private var pending: [Key: Pending] = [:]
    private var scheduledFlush: Task<Void, Never>?
    private var scheduleID: UUID?
    private var isFlushing = false
    private var isPaused = false
    private var drainWaiters: [CheckedContinuation<Void, Never>] = []

    init(
        cloudStore: any MovieCloudBatchWriting,
        debounce: TimeInterval = 0.8,
        contextProvider: @escaping () -> MovieRatingWriteContext,
        beginSync: @escaping () -> Void,
        endSync: @escaping () -> Void,
        networkIsAvailable: @escaping () -> Bool,
        groupIsWritable: @escaping (String?) -> Bool = { _ in true },
        pendingCountDidChange: @escaping (Int, String?) -> Void,
        batchDidSucceed: @escaping (String?) -> Void,
        batchDidFail: @escaping (Error, String?) -> Void,
        dirtyJournal: MovieCloudDirtyJournal,
        waitForDebounce: @escaping (UInt64) async throws -> Void = { try await Task.sleep(nanoseconds: $0) }
    ) {
        self.cloudStore = cloudStore
        self.contextProvider = contextProvider
        self.beginSync = beginSync
        self.endSync = endSync
        self.networkIsAvailable = networkIsAvailable
        self.groupIsWritable = groupIsWritable
        self.pendingCountDidChange = pendingCountDidChange
        self.batchDidSucceed = batchDidSucceed
        self.batchDidFail = batchDidFail
        self.dirtyJournal = dirtyJournal
        self.waitForDebounce = waitForDebounce
        self.debounceNanoseconds = UInt64(max(0.05, debounce) * 1_000_000_000)
    }

    func queueSave(movie: Movie, isBacklog: Bool) {
        let context = contextProvider()
        do { try queueChanges(saves: [(movie, isBacklog)], deleteIDs: []) }
        catch { report(error, context: context) }
    }

    func queueDelete(movieID: UUID) {
        let context = contextProvider()
        do { try queueChanges(saves: [], deleteIDs: [movieID]) }
        catch { report(error, context: context) }
    }

    /// Throws before changing memory or scheduling a batch if the complete diff
    /// cannot be durably recorded in the existing movie journal.
    func queueChanges(saves: [(Movie, Bool)], deleteIDs: [UUID]) throws {
        let context = contextProvider()
        guard groupIsWritable(context.groupId) else {
            throw NSError(domain: "MovieCloudSync", code: 2, userInfo: [
                NSLocalizedDescriptionKey: "Der Filmcache ist nicht lesbar. Änderungen können erst nach seiner Wiederherstellung gespeichert werden."
            ])
        }
        let routed = saves.map { item -> (Movie, Bool) in
            var movie = item.0
            movie.groupId = context.groupId
            return (movie, item.1)
        }
        let entries = try dirtyJournal.recordChanges(saves: routed, deleteIDs: deleteIDs, groupId: context.groupId)
        guard !entries.isEmpty else { return }
        for entry in entries {
            pending[key(movieID: entry.movieId, groupId: context.groupId)] = Pending(entry: entry, context: context)
        }
        publishPendingCount(groupId: context.groupId)
        scheduleFlush()
    }

    /// Switching groups adds the selected group's durable intentions without
    /// throwing away an older group's queued or in-flight writes.
    func restorePendingChangesFromJournal(watchedMovies: [Movie], backlogMovies: [Movie]) {
        let context = contextProvider()
        do {
            let entries = try dirtyJournal.entriesStrict(groupId: context.groupId)
            let group = GroupScopedStorage.syncGroupKey(for: context.groupId)
            pending = pending.filter { $0.key.group != group }
            let watched = Dictionary(watchedMovies.map { ($0.id, $0) }, uniquingKeysWith: { _, last in last })
            let backlog = Dictionary(backlogMovies.map { ($0.id, $0) }, uniquingKeysWith: { _, last in last })
            for entry in entries {
                var resolved = entry
                if entry.operation == .save {
                    guard var movie = entry.movie ?? watched[entry.movieId] ?? backlog[entry.movieId] else {
                        throw NSError(domain: "MovieCloudSync", code: 1, userInfo: [
                            NSLocalizedDescriptionKey: "Eine ausstehende Filmänderung enthält keinen wiederherstellbaren Film."
                        ])
                    }
                    movie.groupId = context.groupId
                    resolved = MovieCloudDirtyJournalEntry(
                        movieId: entry.movieId, operation: entry.operation, token: entry.token,
                        updatedAt: entry.updatedAt, isBacklog: entry.isBacklog ?? (backlog[entry.movieId] != nil), movie: movie
                    )
                }
                pending[key(movieID: entry.movieId, groupId: context.groupId)] = Pending(entry: resolved, context: context)
            }
            publishPendingCount(groupId: context.groupId)
            if !entries.isEmpty { scheduleFlush() }
        } catch { report(error, context: context) }
    }

    #if DEBUG && targetEnvironment(simulator)
    /// Read the in-memory queue without reloading the journal or reporting a refresh.
    func pendingTokensForTesting(groupId: String?) -> [UUID: UUID] {
        let group = GroupScopedStorage.syncGroupKey(for: groupId)
        var result: [UUID: UUID] = [:]
        for (key, value) in pending where key.group == group {
            result[key.movieID] = value.entry.token
        }
        return result
    }
    #endif

    func pendingEntriesForRefresh(groupId: String?) throws -> [MovieCloudDirtyJournalEntry] {
        try dirtyJournal.entriesStrict(groupId: groupId)
    }

    func flushImmediately() {
        cancelScheduledFlush()
        guard !isPaused else { return }
        Task { await self.flushNow() }
    }

    /// Pause before the caller's first suspension so no queued task can start a
    /// write while recovery is acquiring its read-only session.
    func pause() {
        isPaused = true
        cancelScheduledFlush()
    }

    func pauseAndDrain() async {
        pause()
        guard isFlushing else { return }
        await withCheckedContinuation { drainWaiters.append($0) }
    }

    func resume() {
        isPaused = false
        if !pending.isEmpty { scheduleFlush() }
    }

    private func cancelScheduledFlush() {
        scheduledFlush?.cancel()
        scheduledFlush = nil
        scheduleID = nil
    }

    private func scheduleFlush() {
        cancelScheduledFlush()
        guard !isPaused else { return }
        let requestID = UUID()
        scheduleID = requestID
        scheduledFlush = Task { [debounceNanoseconds] in
            do { try await self.waitForDebounce(debounceNanoseconds) }
            catch { return }
            guard !Task.isCancelled, self.scheduleID == requestID, !self.isPaused else { return }
            self.scheduledFlush = nil
            self.scheduleID = nil
            await self.flushNow()
        }
    }

    /// Internal visibility permits controlled transport tests without timers.
    func flushNow() async {
        guard !isPaused, !isFlushing, networkIsAvailable(), !pending.isEmpty else { return }
        isFlushing = true
        beginSync()
        defer {
            endSync()
            isFlushing = false
            let waiters = drainWaiters
            drainWaiters.removeAll()
            for waiter in waiters { waiter.resume() }
        }
        let snapshot = pending
        // Each batch has precisely one immutable original group route.
        let batches = Dictionary(grouping: snapshot.values) { pending in
            BatchKey(group: GroupScopedStorage.syncGroupKey(for: pending.context.groupId), activationID: pending.context.activationID)
        }
        for route in batches.keys.sorted(by: {
            if $0.group == $1.group { return $0.activationID.uuidString < $1.activationID.uuidString }
            return $0.group < $1.group
        }) {
            guard !isPaused else { break }
            let batch = snapshot.filter {
                $0.key.group == route.group && $0.value.context.activationID == route.activationID
                    && pending[$0.key]?.entry.token == $0.value.entry.token
            }
            guard let context = batch.values.first?.context else { continue }
            guard groupIsWritable(context.groupId) else { continue }
            do {
                // Refuse all writes if the durable journal has become unreadable.
                _ = try dirtyJournal.entriesStrict(groupId: context.groupId)
                let entries = batch.values.map(\.entry)
                let saves = entries.compactMap { entry -> (Movie, Bool)? in
                    guard entry.operation == .save, let movie = entry.movie else { return nil }
                    return (movie, entry.isBacklog ?? false)
                }
                try await cloudStore.modifyBatch(
                    saveItems: saves,
                    deleteIDs: entries.filter { $0.operation == .delete }.map(\.movieId),
                    groupIdForDeletes: context.groupId
                )
                for (key, sent) in batch {
                    try dirtyJournal.removeStrict(movieID: key.movieID, matchingToken: sent.entry.token, groupId: sent.context.groupId)
                    if pending[key]?.entry.token == sent.entry.token { pending.removeValue(forKey: key) }
                }
                publishPendingCount(groupId: context.groupId)
                if contextProvider() == context { batchDidSucceed(context.groupId) }
            } catch {
                report(error, context: context)
                publishPendingCount(groupId: context.groupId)
            }
        }
        // Only a newer intention needs another immediate pass. Failed requests
        // wait for a deliberate retry/reconnect rather than spinning forever.
        let hasNewer = pending.contains { snapshot[$0.key]?.entry.token != $0.value.entry.token }
        if hasNewer { scheduleFlush() }
    }

    private func key(movieID: UUID, groupId: String?) -> Key {
        Key(group: GroupScopedStorage.syncGroupKey(for: groupId), movieID: movieID)
    }

    private func publishPendingCount(groupId: String?) {
        let group = GroupScopedStorage.syncGroupKey(for: groupId)
        pendingCountDidChange(pending.keys.filter { $0.group == group }.count, groupId)
    }

    private func report(_ error: Error, context: MovieRatingWriteContext) {
        if contextProvider() == context { batchDidFail(error, context.groupId) }
    }
}
