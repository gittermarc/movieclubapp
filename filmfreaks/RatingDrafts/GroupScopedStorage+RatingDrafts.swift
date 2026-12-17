import Foundation

extension GroupScopedStorage {
    /// Canonical path for a new group. Existing UUID directories are resolved
    /// on the draft disk queue, never as part of key construction.
    nonisolated static func ratingDraftURL(root: URL, key: RatingDraftKey) -> URL {
        ratingDraftURL(in: groupDirectoryURL(root: root, groupId: key.groupId), key: key)
    }

    nonisolated static func ratingDraftURL(in group: URL, key: RatingDraftKey) -> URL {
        // nil and a named legacy group called "default" share the historical group
        // directory, so drafts explicitly distinguish these two routing contexts.
        group
            .appendingPathComponent("rating_drafts", isDirectory: true)
            .appendingPathComponent(key.groupId == nil ? "local" : "group", isDirectory: true)
            .appendingPathComponent(key.movieId.uuidString.lowercased(), isDirectory: true)
            .appendingPathComponent(key.reviewerId.uuidString.lowercased() + ".json")
    }
}
