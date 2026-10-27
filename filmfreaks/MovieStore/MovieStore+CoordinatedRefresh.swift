import Foundation

/// A retained pass carries the outcome for its own waiters even if a successor
/// has already started before those waiters resume on the main actor.
@MainActor
final class MovieCloudRefreshPass {
    let context: MovieRatingWriteContext
    let runtimeID: UUID
    let routingRevision: UUID
    let coordinated: Bool
    var result: DomainRefreshResult?

    init(store: MovieStore, coordinated: Bool) {
        context = store.ratingWriteContext
        runtimeID = store.cloudRefreshRuntimeID
        routingRevision = GroupContextStore.revision(defaults: store.defaults)
        self.coordinated = coordinated
    }
}

internal extension MovieStore {
    /// Account/session changes invalidate reads without invalidating a durable
    /// editor context, removing routing metadata or changing the selected group.
    func invalidateCloudRefreshRuntime() {
        invalidateOptionalMovieMetadata()
        cloudRefreshRuntimeID = UUID()
        lastRefreshAt = nil
    }

    /// A pure join for a suitable pass. A failed early ordinary read or a pass
    /// from older routing is followed by one shared coordinated pass. Joining a
    /// coordinated failure returns that actual failure rather than retrying it.
    func refreshFromCloudResult(
        context: MovieRatingWriteContext, force: Bool = true
    ) async -> DomainRefreshResult {
        let runtimeID = cloudRefreshRuntimeID
        guard movieRefreshContextIsCurrent(context, runtimeID: runtimeID) else { return .superseded }
        guard cloudLoader != nil else { return .skipped }
        guard !isRepairingMovieCache else { return .skipped }
        flushPendingCloudChanges()

        while isRefreshingFromCloud {
            let running = currentCloudRefreshPass
            guard await cloudRefreshCompletion.wait(),
                  movieRefreshContextIsCurrent(context, runtimeID: runtimeID) else { return .superseded }
            if let running, movieRefreshPassIsCurrent(running), let result = running.result {
                if running.coordinated || result == .succeeded { return result }
            }
        }
        guard movieRefreshContextIsCurrent(context, runtimeID: runtimeID) else { return .superseded }
        if !force, let last = lastRefreshAt, Date().timeIntervalSince(last) < minRefreshInterval,
           let completed = lastCloudRefreshPass, movieRefreshPassIsCurrent(completed),
           completed.result == .succeeded {
            return .succeeded
        }
        return await loadFromCloud(coordinated: true)
    }

    func movieRefreshContextIsCurrent(_ context: MovieRatingWriteContext, runtimeID: UUID) -> Bool {
        ratingWriteContext == context && cloudRefreshRuntimeID == runtimeID && !Task.isCancelled
    }

    func movieRefreshPassIsCurrent(_ pass: MovieCloudRefreshPass) -> Bool {
        movieRefreshContextIsCurrent(pass.context, runtimeID: pass.runtimeID)
            && GroupContextStore.revision(defaults: defaults) == pass.routingRevision
            && !isRepairingMovieCache
    }
}
