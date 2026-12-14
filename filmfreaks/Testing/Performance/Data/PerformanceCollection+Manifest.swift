#if DEBUG
import Foundation

extension PerformanceCollection {
    /// A version identifies the complete recipe, including title, rating and poster assignments.
    nonisolated struct Manifest: Codable, Equatable {
        let version: Int
        let groupID: String
        let total: Int
        let watched: Int
        let unknownWatchedDates: Int
        let backlog: Int
        let profiles: Int
        let posters: Int
        let watchedBytes: Int
        let backlogBytes: Int
        let profileBytes: Int

        @MainActor
        init(count: Int, groupID: String, resources: DataSafetyResources) throws {
            version = PerformanceCollection.version
            self.groupID = groupID
            total = count
            watched = PerformanceCollection.watchedCount(count)
            unknownWatchedDates = watched / 5
            backlog = count - watched
            profiles = PerformanceCollection.members.count
            posters = PerformanceCollection.posterPaths.count
            let directory = GroupScopedStorage.groupDirectoryURL(root: resources.rootURL, groupId: groupID)
            guard FileManager.default.fileExists(atPath: directory.path) else {
                throw Failure.manifestMismatch
            }
            @MainActor func fileSize(_ kind: PersistenceManager.Kind) throws -> Int {
                let url = resources.persistence.fileURLForTesting(kind: kind, groupId: groupID)
                let attributes = try url.resourceValues(forKeys: [.fileSizeKey, .isRegularFileKey, .isSymbolicLinkKey])
                guard attributes.isRegularFile == true, attributes.isSymbolicLink != true,
                      let bytes = attributes.fileSize, bytes > 2 else { throw Failure.manifestMismatch }
                return bytes
            }
            watchedBytes = try fileSize(.watchedMovies)
            backlogBytes = try fileSize(.backlogMovies)
            profileBytes = try fileSize(.users)
        }
    }
}
#endif
