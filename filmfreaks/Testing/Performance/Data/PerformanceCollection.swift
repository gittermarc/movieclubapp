#if DEBUG
import Foundation

/// Preparation is a separate process. A missing file, old dataset or interrupted
/// seed must fail the measurement rather than make it time a replacement dataset.
@MainActor
enum PerformanceCollection {
    static let version = 1
    static let sizes = [100, 1_000, 5_000]
    private static let shellMarker = "shell-collections-v1"

    static func watchedCount(_ count: Int) -> Int { count * 4 / 5 }

    static func prepare(count: Int, groupID: String, resources: DataSafetyResources) throws {
        try checkRequest(count, groupID: groupID)
        let url = manifestURL(resources)
        if FileManager.default.fileExists(atPath: url.path) {
            try validate(count: count, groupID: groupID, resources: resources)
            return
        }
        let root = resources.rootURL
        let group = GroupScopedStorage.groupDirectoryURL(root: root, groupId: groupID)
        guard try !AppShellUITestSessionSeed.isPrepared(shellMarker, root: root),
              !FileManager.default.fileExists(atPath: group.path) else {
            throw Failure.existingData
        }
        let split = watchedCount(count)
        // The shell seed flushes, reloads and compares all three arrays before
        // marking its work complete. A failed prepare cannot authorize a relaunch.
        try AppShellUITestCollectionSeed.prepare(root: root, persistence: resources.persistence,
            groups: [groupID],
            movies: { movies(indices: 0..<split, groupID: $0, watched: true) },
            backlog: { movies(indices: split..<count, groupID: $0, watched: false) },
            members: members)
        let manifest = try Manifest(count: count, groupID: groupID, resources: resources)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .prettyPrinted]
        try encoder.encode(manifest).write(to: url, options: .atomic)
        try validate(count: count, groupID: groupID, resources: resources)
    }

    /// Two small markers and file attributes only. MovieStore and UserStore own the reads.
    static func validate(count: Int, groupID: String, resources: DataSafetyResources) throws {
        try checkRequest(count, groupID: groupID)
        let data = try Data(contentsOf: manifestURL(resources))
        let saved = try JSONDecoder().decode(Manifest.self, from: data)
        guard try AppShellUITestSessionSeed.isPrepared(shellMarker, root: resources.rootURL),
              saved == (try Manifest(count: count, groupID: groupID, resources: resources)) else {
            throw Failure.manifestMismatch
        }
    }

    /// Constant-size checks after the timed store construction. Full value
    /// equality is checked at preparation time, outside the measured process.
    static func validateLoaded(count: Int, groupID: String, movies: [Movie], backlog: [Movie],
                               users: [User]) throws {
        try checkRequest(count, groupID: groupID)
        let split = watchedCount(count)
        guard users == members, movies.count == split, backlog.count == count - split,
              movies.first?.id == movieID(0), movies.last?.id == movieID(split - 1),
              backlog.first?.id == movieID(split), backlog.last?.id == movieID(count - 1),
              movies.first?.groupId == groupID, backlog.first?.groupId == groupID,
              movies.first?.watchedDate == latestViewing, movies.last?.watchedDate == nil else {
            throw Failure.loadedDataMismatch
        }
    }

    static func manifestURL(_ resources: DataSafetyResources) -> URL {
        resources.rootURL.appendingPathComponent("performance-collection.json")
    }

    private static func checkRequest(_ count: Int, groupID: String) throws {
        guard DataSafetyRuntime.requiresIsolation, sizes.contains(count), !groupID.isEmpty else {
            throw Failure.invalidRequest
        }
    }

    nonisolated enum Failure: Error, Equatable {
        case invalidRequest, existingData, manifestMismatch, loadedDataMismatch
    }
}
#endif
