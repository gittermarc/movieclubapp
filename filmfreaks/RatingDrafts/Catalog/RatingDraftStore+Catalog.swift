import Foundation

extension RatingDraftStore {
    /// Warm values and pending edits already live in this same cache. Only
    /// unknown keys enter the single serial batch; this never enumerates disk.
    func loadSummaries(in scope: RatingDraftCatalogScope, requestID: UUID,
                       retryFailures: Bool = false) async -> RatingDraftCatalogSnapshot {
        await readDrafts(keys: scope.keys, retryFailures: retryFailures)
        return summaries(in: scope, requestID: requestID)
    }

    /// A synchronous metadata projection. A cached absence creates no row.
    func summaries(in scope: RatingDraftCatalogScope, requestID: UUID) -> RatingDraftCatalogSnapshot {
        var entries: [RatingDraftSummary] = []
        var hasLoading = false
        var hasFailure = false
        var hasReadableDraft = false
        for key in scope.keys {
            let draft = drafts[key]
            let status: RatingDraftSummary.Status
            if let message = errors[key] {
                status = .failed(message)
                hasFailure = true
            } else if loaded.contains(key) {
                guard draft != nil else { continue }
                status = .ready
            } else {
                status = .loading
                hasLoading = true
            }
            hasReadableDraft = hasReadableDraft || draft != nil
            entries.append(RatingDraftSummary(key: key, draftID: draft?.id,
                revision: draft?.revision, updatedAt: draft?.updatedAt, status: status))
        }
        entries.sort {
            if $0.updatedAt != $1.updatedAt {
                return ($0.updatedAt ?? .distantPast) > ($1.updatedAt ?? .distantPast)
            }
            return $0.key.movieId.uuidString < $1.key.movieId.uuidString
        }
        let status: RatingDraftCatalogSnapshot.Status
        if hasLoading { status = .loading }
        else if hasFailure { status = hasReadableDraft ? .partial : .failed }
        else { status = .loaded }
        return RatingDraftCatalogSnapshot(scope: scope, requestID: requestID,
            storeRevision: catalogRevision, status: status, summaries: entries)
    }
}
