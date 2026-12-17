import Foundation

/// This synchronous boundary is invoked exclusively on the draft disk queue.
nonisolated protocol RatingDraftFileAccess: Sendable {
    func draftEntry(at url: URL) throws -> RatingDraftPathEntry
    func readDataIfPresent(at url: URL) throws -> Data?
    func writeDataAtomically(_ data: Data, to url: URL) throws
    func removeFileIfPresent(at url: URL) throws
}

extension RatingDraftFileAccess {
    // Only actual absence is an empty result. Visibility alone is insufficient
    // to distinguish a missing path from an unreadable one.
    nonisolated func draftEntry(at url: URL) throws -> RatingDraftPathEntry {
        let attributes: [FileAttributeKey: Any]
        do {
            attributes = try FileManager.default.attributesOfItem(atPath: url.path)
        } catch let error as CocoaError where error.code == .fileReadNoSuchFile || error.code == .fileNoSuchFile {
            return .missing
        }
        let type = attributes[.type] as? FileAttributeType
        if type == .typeDirectory {
            return .directory(device: (attributes[.systemNumber] as? NSNumber)?.uint64Value,
                              inode: (attributes[.systemFileNumber] as? NSNumber)?.uint64Value,
                              visible: FileManager.default.fileExists(atPath: url.path))
        }
        if type == .typeRegular { return .file }
        throw RatingDraftPersistenceError.invalidLocation
    }
}

nonisolated struct AtomicRatingDraftFileAccess: RatingDraftFileAccess {
    func readDataIfPresent(at url: URL) throws -> Data? {
        do {
            return try Data(contentsOf: url)
        } catch let error as CocoaError where error.code == .fileReadNoSuchFile {
            return nil
        }
    }

    func writeDataAtomically(_ data: Data, to url: URL) throws {
        try prepareDirectory(url.deletingLastPathComponent())
        try data.write(to: url, options: [.atomic])
    }

    // The collection can already own groups/<UUID> with the original spelling.
    // Stop at the first directory the file system recognises. Do not recreate
    // shared ancestors or change the canonical lookup key on case-sensitive disks.
    private func prepareDirectory(_ directory: URL) throws {
        let files = FileManager.default
        var missing: [URL] = []
        var current = directory
        var isDirectory: ObjCBool = false
        while !files.fileExists(atPath: current.path, isDirectory: &isDirectory) {
            let parent = current.deletingLastPathComponent()
            guard parent.path != current.path else { throw CocoaError(.fileNoSuchFile) }
            missing.append(current)
            current = parent
        }
        guard isDirectory.boolValue else { throw CocoaError(.fileWriteFileExists) }

        for component in missing.reversed() {
            do {
                try files.createDirectory(at: component, withIntermediateDirectories: false)
            } catch let error as CocoaError where error.code == .fileWriteFileExists {
                // Another store may have created exactly this directory.
                guard files.fileExists(atPath: component.path, isDirectory: &isDirectory),
                      isDirectory.boolValue else { throw error }
            }
        }
    }

    func removeFileIfPresent(at url: URL) throws {
        do {
            try FileManager.default.removeItem(at: url)
        } catch let error as CocoaError where error.code == .fileNoSuchFile {
            return
        }
    }
}

nonisolated enum RatingDraftPersistenceError: Error, Equatable, LocalizedError {
    case notLoaded
    case unsupportedVersion(Int)
    case identityMismatch
    case invalidTimestamp
    case conflictingLocations
    case invalidLocation

    var errorDescription: String? {
        switch self {
        case .notLoaded: return "Der Entwurf konnte noch nicht geladen werden."
        case .unsupportedVersion: return "Dieser Entwurf stammt aus einer neueren App-Version und bleibt erhalten."
        case .identityMismatch: return "Die gespeicherte Entwurfszuordnung ist ungültig. Die Datei bleibt erhalten."
        case .invalidTimestamp: return "Der Änderungszeitpunkt des Entwurfs ist ungültig."
        case .conflictingLocations: return "Dieser Entwurf liegt in zwei Gruppenordnern vor. Beide Dateien bleiben erhalten."
        case .invalidLocation: return "Der Speicherort des Entwurfs ist nicht verwendbar. Die vorhandenen Daten bleiben erhalten."
        }
    }
}
