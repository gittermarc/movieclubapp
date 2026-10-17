import Foundation

extension RatingCloudDirtyJournal {
    /// Discovery never resets or silently excludes an unreadable journal. Its path
    /// identifies a restore candidate; `entries(groupId:)` validates that candidate
    /// independently, so a damaged group cannot prevent another group's recovery.
    func storedGroupIDs() throws -> [String?] {
        let groups = rootURL.appendingPathComponent(GroupScopedStorage.groupsFolderName, isDirectory: true)
        guard try fileSystem.fileExists(at: groups) else { return [] }
        var discovered = Set<String?>()
        for directory in try fileSystem.contentsOfDirectory(at: groups) {
            let folder = directory.lastPathComponent
            guard let inferred = folder.removingPercentEncoding,
                  !inferred.isEmpty,
                  GroupScopedStorage.safeGroupFolderName(for: inferred) == folder else { continue }
            let namedURL = journalURL(groupId: inferred)
            if isRestoreCandidate(namedURL) {
                discovered.insert(checkedHeaderGroup(at: namedURL, inferredGroup: inferred))
            }
            if folder == GroupScopedStorage.defaultGroupFolderName {
                let defaultURL = journalURL(groupId: nil)
                if isRestoreCandidate(defaultURL) { discovered.insert(nil) }
            }
        }
        return discovered.sorted { ($0 ?? "") < ($1 ?? "") }
    }

    private func isRestoreCandidate(_ url: URL) -> Bool {
        do { return try fileSystem.fileExists(at: url) }
        catch { return true } // The per-group restore must surface the actual I/O error.
    }

    private func checkedHeaderGroup(at url: URL, inferredGroup: String) -> String {
        guard let data = try? fileSystem.read(at: url),
              let header = try? JSONDecoder().decode(StoredRatingGroupHeader.self, from: data),
              let groupId = header.groupId,
              journalURL(groupId: groupId).standardizedFileURL == url.standardizedFileURL else {
            return inferredGroup
        }
        return groupId
    }
}

private nonisolated struct StoredRatingGroupHeader: Decodable {
    let groupId: String?
}
