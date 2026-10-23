import Combine
import Foundation

/// Drafts have their own local files and never enter MovieStore or the sync journals.
/// Admission into memory is synchronous; encoding and atomic disk writes are serialized
/// off the MainActor. Call flush at a lifecycle boundary and handle its error explicitly.
@MainActor
final class RatingDraftStore: ObservableObject {
    static let shared = RatingDraftStore()

    @Published private(set) var errors: [RatingDraftKey: String] = [:]
    /// Published after the keyed state is coherent, including failures and absence.
    @Published private(set) var catalogRevision: UInt64 = 0
    private let catalogChangeSubject = PassthroughSubject<UInt64, Never>()
    var catalogChanges: AnyPublisher<UInt64, Never> { catalogChangeSubject.eraseToAnyPublisher() }
    private struct PendingWrite {
        let draft: RatingDraft
        let generation: UInt64
    }

    let disk: RatingDraftDiskStorage
    private let timing: any RatingSyncTiming
    private let debounce: TimeInterval
    // Owned only here; the reading extension joins the same cache and disk queue.
    var loaded: Set<RatingDraftKey> = []
    var drafts: [RatingDraftKey: RatingDraft] = [:]
    var readFailures: [RatingDraftKey: any Error] = [:]
    var readVersions: [RatingDraftKey: UUID] = [:]
    var reads: [RatingDraftKey: RatingDraftReadBatch] = [:]
    private var pending: [RatingDraftKey: PendingWrite] = [:]
    private var generations: [RatingDraftKey: UInt64] = [:]
    private var scheduled: [RatingDraftKey: Task<Void, Never>] = [:]

    init(
        rootURL: URL? = nil, fileAccess: (any RatingDraftFileAccess)? = nil,
        timing: (any RatingSyncTiming)? = nil, debounce: TimeInterval = 0.3
    ) {
        disk = RatingDraftDiskStorage(
            rootURL: rootURL ?? GroupScopedStorage.applicationSupportRootURL(),
            fileAccess: fileAccess ?? AtomicRatingDraftFileAccess()
        )
        self.timing = timing ?? SystemRatingSyncTiming()
        self.debounce = debounce.isFinite ? max(0, debounce) : 0.3
    }

    deinit {
        for task in scheduled.values { task.cancel() }
    }

    /// Reading an absent draft does not create a directory, file or editor revision.
    func load(key: RatingDraftKey) async throws -> RatingDraft? {
        if loaded.contains(key) { return drafts[key] }
        await readDrafts(keys: [key], retryFailures: true)
        if loaded.contains(key) { return drafts[key] }
        throw readFailures[key] ?? RatingDraftPersistenceError.notLoaded
    }

    func latestDraft(key: RatingDraftKey) -> RatingDraft? { drafts[key] }
    func errorMessage(key: RatingDraftKey) -> String? { errors[key] }

    /// A successful read is required first: failed/corrupt reads cannot be treated as empty.
    func stage(_ draft: RatingDraft) throws {
        guard loaded.contains(draft.key) else { throw RatingDraftPersistenceError.notLoaded }
        guard draft.schemaVersion == RatingDraft.currentSchemaVersion else {
            throw RatingDraftPersistenceError.unsupportedVersion(draft.schemaVersion)
        }
        guard draft.updatedAt.timeIntervalSinceReferenceDate.isFinite else {
            throw RatingDraftPersistenceError.invalidTimestamp
        }
        guard drafts[draft.key] != draft else { return }
        let generation = nextGeneration(for: draft.key)
        drafts[draft.key] = draft
        pending[draft.key] = PendingWrite(draft: draft, generation: generation)
        schedule(key: draft.key)
        metadataDidChange(keys: [draft.key])
    }

    /// Checkpoints all snapshots present when called. Newer edits remain pending and
    /// keep their own scheduled write; completing an older write never clears them.
    func flush(key: RatingDraftKey? = nil) async throws {
        let snapshots: [RatingDraftKey: PendingWrite]
        if let key, let snapshot = pending[key] {
            snapshots = [key: snapshot]
        } else if key == nil {
            snapshots = pending
        } else {
            snapshots = [:]
        }
        var firstError: (any Error)?
        for (key, snapshot) in snapshots {
            if pending[key]?.generation == snapshot.generation {
                scheduled.removeValue(forKey: key)?.cancel()
            }
            do { try await persist(snapshot) }
            catch { if firstError == nil { firstError = error } }
        }
        if let firstError { throw firstError }
    }

    /// Compare-and-remove protects edits made while an explicit rating save was running.
    @discardableResult
    func remove(key: RatingDraftKey, matchingRevision revision: UUID) async throws -> Bool {
        guard loaded.contains(key) else { throw RatingDraftPersistenceError.notLoaded }
        guard let draft = drafts[key], draft.revision == revision else { return false }
        let generation = nextGeneration(for: key)
        scheduled.removeValue(forKey: key)?.cancel()
        do {
            try await disk.remove(key: key, generation: generation)
            guard generations[key] == generation, drafts[key]?.revision == revision else { return false }
            pending.removeValue(forKey: key)
            drafts.removeValue(forKey: key)
            setError(nil, key: key)
            metadataDidChange(keys: [key])
            return true
        } catch {
            // remove reserved a later generation on the disk queue. Reissue the
            // retained draft after that generation so a retry cannot be skipped.
            if generations[key] == generation, drafts[key]?.revision == revision {
                let retryGeneration = nextGeneration(for: key)
                pending[key] = PendingWrite(draft: draft, generation: retryGeneration)
                schedule(key: key)
                recordError(error.localizedDescription, key: key)
            }
            throw error
        }
    }

    private func nextGeneration(for key: RatingDraftKey) -> UInt64 {
        let next = generations[key, default: 0] + 1
        generations[key] = next
        readVersions[key] = UUID()
        return next
    }

    private func schedule(key: RatingDraftKey) {
        scheduled.removeValue(forKey: key)?.cancel()
        let timing = timing
        let delay = debounce
        let generation = generations[key]
        scheduled[key] = Task { @MainActor [weak self] in
            do {
                try await timing.sleep(for: delay)
                try Task.checkCancellation()
                guard let self, let snapshot = self.pending[key] else { return }
                try await self.persist(snapshot)
            } catch is CancellationError {
                return
            } catch {
                // persist records the keyed error and retains the pending snapshot.
                if self?.generations[key] == generation {
                    self?.recordError(error.localizedDescription, key: key)
                }
            }
        }
    }

    private func persist(_ snapshot: PendingWrite) async throws {
        let key = snapshot.draft.key
        do {
            try await disk.write(snapshot.draft, generation: snapshot.generation)
            if pending[key]?.generation == snapshot.generation {
                pending.removeValue(forKey: key)
                scheduled.removeValue(forKey: key)
                recordError(nil, key: key)
            }
        } catch {
            if generations[key] == snapshot.generation {
                recordError(error.localizedDescription, key: key)
            }
            throw error
        }
    }

    /// Mutate all cache fields first, then publish exactly one metadata change.
    func metadataDidChange(keys: Set<RatingDraftKey>) {
        for key in keys { readVersions[key] = UUID() }
        catalogRevision &+= 1
        // @Published emits in willSet. Readers need the fully committed revision.
        catalogChangeSubject.send(catalogRevision)
    }

    @discardableResult
    func setError(_ message: String?, key: RatingDraftKey) -> Bool {
        guard errors[key] != message else { return false }
        errors[key] = message
        return true
    }

    private func recordError(_ message: String?, key: RatingDraftKey) {
        if setError(message, key: key) { metadataDidChange(keys: [key]) }
    }
}
