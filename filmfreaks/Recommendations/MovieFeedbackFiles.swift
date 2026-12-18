import Foundation
import CryptoKit

/// Keep both payloads and administrative files on this device. A failure
/// to mark the destination as local stops the write before replacement.
nonisolated struct MovieFeedbackFiles: PersistenceFileAccess {
    private let disk = AtomicPersistenceFileAccess()

    func readDataIfPresent(at url: URL) throws -> Data? {
        try disk.readDataIfPresent(at: url)
    }

    func writeDataAtomically(_ data: Data, to url: URL) throws {
        var directory = url.deletingLastPathComponent()
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try directory.setResourceValues(values)
        try data.write(to: url, options: [.atomic, .completeFileProtection])
    }

    func removeDirectoryIfPresent(at url: URL) throws {
        try disk.removeDirectoryIfPresent(at: url)
    }
}

extension MovieFeedbackArchive {
    /// Never reuse the historical groups/default directory. The dedicated
    /// local name and fixed-size hex keys work on case-insensitive volumes.
    nonisolated static func groupKey(_ groupID: String?) -> String {
        guard let id = MovieFeedbackScope.canonical(groupID) else { return "local" }
        return "group-" + SHA256.hash(data: Data(id.utf8)).map { String(format: "%02x", $0) }.joined()
    }

    private var directory: URL { root.appendingPathComponent("MovieFeedback", isDirectory: true) }
    private var groups: URL { directory.appendingPathComponent("groups", isDirectory: true) }
    var controlDirectory: URL { directory.appendingPathComponent("control", isDirectory: true) }

    func groupDirectory(_ groupID: String?) -> URL {
        groups.appendingPathComponent(Self.groupKey(groupID), isDirectory: true)
    }

    func url(for scope: MovieFeedbackScope) -> URL {
        groupDirectory(scope.groupID).appendingPathComponent(scope.memberID.uuidString.lowercased() + ".json")
    }

    func validateControlPath(_ url: URL) throws {
        guard url.isFileURL else { throw MovieFeedbackError.unavailable }
        if url.path == controlDirectory.path {
            try validate([root, directory, controlDirectory])
            return
        }
        _ = try controlFileExists(url)
    }

    func controlFileExists(_ url: URL) throws -> Bool {
        try validate([root, directory, controlDirectory])
        guard url.isFileURL, url.deletingLastPathComponent().path == controlDirectory.path,
              !["", ".", ".."].contains(url.lastPathComponent) else { throw MovieFeedbackError.unavailable }
        return try check(url, type: .typeRegular)
    }

    func validateGroup(_ groupID: String?) throws -> Bool {
        try validate([root, directory, groups])
        return try check(groupDirectory(groupID), type: .typeDirectory)
    }

    func validateFile(_ scope: MovieFeedbackScope) throws -> Bool {
        _ = try validateGroup(scope.groupID)
        return try check(url(for: scope), type: .typeRegular)
    }

    private func validate(_ directories: [URL]) throws {
        guard root.isFileURL else { throw MovieFeedbackError.unavailable }
        for directory in directories { _ = try check(directory, type: .typeDirectory) }
    }

    /// Check every owned path component. A link, permission error or wrong
    /// file type must not look like the first launch of an empty profile.
    private func check(_ url: URL, type: FileAttributeType) throws -> Bool {
        do {
            let attributes = try FileManager.default.attributesOfItem(atPath: url.path)
            guard attributes[.type] as? FileAttributeType == type else { throw MovieFeedbackError.unavailable }
            if type == .typeRegular, (attributes[.referenceCount] as? NSNumber)?.intValue != 1 {
                throw MovieFeedbackError.unavailable
            }
            return true
        } catch let error as CocoaError where error.code == .fileReadNoSuchFile || error.code == .fileNoSuchFile {
            return false
        } catch {
            throw MovieFeedbackError.unavailable
        }
    }
}
