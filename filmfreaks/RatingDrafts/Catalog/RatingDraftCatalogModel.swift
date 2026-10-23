import Combine
import Foundation

/// Window-owned read presentation. It has no editor, write or submission API.
@MainActor
final class RatingDraftCatalogModel: ObservableObject {
    @Published private var publication = RatingDraftCatalogSnapshot.unavailable(requestID: UUID())
    let store: RatingDraftStore
    private var storeObservation: AnyCancellable?
    var sourceObservations: [AnyCancellable] = []
    var boundSourceIDs: [ObjectIdentifier] = []
    var scopeProvider: (() -> RatingDraftCatalogScope?)?
    var profileActivationID = UUID()
    private var scope: RatingDraftCatalogScope?
    private var generation = UUID()
    private var readTask: Task<Void, Never>?
    private var sourceTask: Task<Void, Never>?

    init(store: RatingDraftStore) {
        self.store = store
        storeObservation = store.catalogChanges.sink { [weak self] _ in
            self?.publishCurrentMetadata()
        }
    }

    deinit {
        readTask?.cancel()
        sourceTask?.cancel()
    }

    /// Check live sources even in the interval before a queued source capture.
    var snapshot: RatingDraftCatalogSnapshot {
        guard scopeIsCurrent else { return .unavailable(requestID: generation) }
        return publication
    }

    func isCurrent(_ value: RatingDraftCatalogSnapshot) -> Bool {
        scopeIsCurrent && value.scope == scope && value.requestID == generation
            && value.storeRevision == store.catalogRevision
    }

    /// Injected callers must deliver changes synchronously, using new activation
    /// tokens on a roundtrip. The store-bound adapter does this automatically.
    func update(scope newScope: RatingDraftCatalogScope?) {
        guard scope != newScope else {
            publishCurrentMetadata()
            return
        }
        invalidate()
        scope = newScope
        guard let newScope else { return }
        publishCurrentMetadata()
        startRead(scope: newScope, retryFailures: false)
    }

    /// Explicit read retry only. A write/remove failure stays with its owner.
    func retryFailedReads() {
        guard let scope, scopeIsCurrent else { return }
        generation = UUID()
        readTask?.cancel()
        publishCurrentMetadata()
        startRead(scope: scope, retryFailures: true)
    }

    func stop() {
        sourceTask?.cancel()
        sourceTask = nil
        sourceObservations.removeAll()
        boundSourceIDs = []
        scopeProvider = nil
        invalidate()
    }

    /// Publisher callbacks run in willSet. Retire rights now; read the completed
    /// source mutation in a coalesced MainActor task, never from a view body.
    func sourceWillChange(retiresProfile: Bool = false) {
        if retiresProfile { profileActivationID = UUID() }
        invalidate()
        sourceTask?.cancel()
        let requestID = generation
        sourceTask = Task { @MainActor [weak self] in
            guard let self, !Task.isCancelled, self.generation == requestID else { return }
            self.update(scope: self.scopeProvider?())
        }
    }

    private var scopeIsCurrent: Bool {
        guard let scope else { return false }
        return scopeProvider.map { $0() == scope } ?? true
    }

    private func invalidate() {
        generation = UUID()
        readTask?.cancel()
        readTask = nil
        scope = nil
        publication = .unavailable(requestID: generation)
    }

    private func publishCurrentMetadata() {
        guard let scope, scopeIsCurrent else { return }
        publication = store.summaries(in: scope, requestID: generation)
    }

    private func startRead(scope: RatingDraftCatalogScope, retryFailures: Bool) {
        let requestID = generation
        let store = store
        readTask = Task { @MainActor [weak self] in
            guard !Task.isCancelled, self?.generation == requestID,
                  self?.scope == scope, self?.scopeIsCurrent == true else { return }
            let result = await store.loadSummaries(in: scope, requestID: requestID, retryFailures: retryFailures)
            guard let self, !Task.isCancelled, self.generation == requestID,
                  self.scope == scope, self.scopeIsCurrent,
                  result.scope == scope, result.requestID == requestID else { return }
            // The await may have yielded after result was measured. Reproject
            // current owner metadata so a newer staging/error/removal wins.
            self.publication = store.summaries(in: scope, requestID: requestID)
            self.readTask = nil
        }
    }
}
