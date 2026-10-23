import Foundation

extension RatingDraftStore {
    /// One queue submission for all unknown keys. Overlapping editor/catalog
    /// requests join their existing receipts rather than reading a file twice.
    func readDrafts(keys: Set<RatingDraftKey>, retryFailures: Bool = false) async {
        let missing = keys.filter {
            !loaded.contains($0) && reads[$0] == nil && (retryFailures || readFailures[$0] == nil)
        }
        if !missing.isEmpty {
            var versions: [RatingDraftKey: UUID] = [:]
            for key in missing {
                let version = readVersions[key] ?? UUID()
                readVersions[key] = version
                versions[key] = version
            }
            let disk = disk
            let requestedKeys = missing.sorted { $0.movieId.uuidString < $1.movieId.uuidString }
            let batch = RatingDraftReadBatch(id: UUID(), versions: versions,
                task: Task { await disk.load(keys: requestedKeys) })
            for key in missing { reads[key] = batch }
        }
        // Capture before suspension: a later request cannot give this one new rights.
        var batches: [UUID: RatingDraftReadBatch] = [:]
        for key in keys {
            if let batch = reads[key] { batches[batch.id] = batch }
        }
        for batch in batches.values {
            let results = await batch.task.value
            var changed: Set<RatingDraftKey> = []
            for (key, version) in batch.versions {
                guard reads[key]?.id == batch.id else { continue }
                reads.removeValue(forKey: key)
                guard readVersions[key] == version, !loaded.contains(key),
                      let result = results[key] else { continue }
                switch result {
                case .success(let draft):
                    drafts[key] = draft
                    loaded.insert(key)
                    readFailures.removeValue(forKey: key)
                    setError(nil, key: key)
                case .failure(let error):
                    readFailures[key] = error
                    setError(error.localizedDescription, key: key)
                }
                changed.insert(key)
            }
            if !changed.isEmpty { metadataDidChange(keys: changed) }
        }
    }
}
