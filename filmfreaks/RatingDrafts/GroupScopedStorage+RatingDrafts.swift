import Foundation

extension GroupScopedStorage {
    nonisolated static func ratingDraftURL(root: URL, key: RatingDraftKey) -> URL {
        // nil and a named legacy group called "default" share the historical group
        // directory, so drafts explicitly distinguish these two routing contexts.
        groupDirectoryURL(root: root, groupId: key.groupId)
            .appendingPathComponent("rating_drafts", isDirectory: true)
            .appendingPathComponent(key.groupId == nil ? "local" : "group", isDirectory: true)
            .appendingPathComponent(key.movieId.uuidString.lowercased(), isDirectory: true)
            .appendingPathComponent(key.reviewerId.uuidString.lowercased() + ".json")
    }
}
