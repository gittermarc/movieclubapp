import Foundation

/// Narrow on-disk transaction for the two existing movie cache files. This is
/// neither an upload queue nor a new movie payload format. A prepared marker
/// means that both original caches must be restored before either can be read.
nonisolated enum MovieCacheRecoveryTransaction {
    static let cacheFileNames = ["movies_watched.json", "movies_backlog.json"]
    static let markerFileName = ".movie-cache-recovery.json"

    private nonisolated enum Phase: String, Codable { case prepared, committed }

    private nonisolated struct Checkpoint: Codable {
        let version: Int
        let id: UUID
        let groupFolder: String
        let createdAt: Date
        let existingCacheFiles: [String]
        var phase: Phase
    }

    static func replace(
        watched: Data,
        backlog: Data,
        groupDirectory: URL,
        backupRoot: URL,
        metadata: Data?,
        fileAccess: any PersistenceFileAccess
    ) throws -> URL {
        let fileManager = FileManager.default
        let id = UUID()
        let backupDirectory = backupRoot
            .appendingPathComponent(groupDirectory.lastPathComponent, isDirectory: true)
            .appendingPathComponent(id.uuidString.lowercased(), isDirectory: true)
        let originalsDirectory = backupDirectory.appendingPathComponent("original", isDirectory: true)
        let markerURL = groupDirectory.appendingPathComponent(markerFileName)

        // Read both originals before doing any replacement. A damaged original
        // remains useful evidence and is backed up verbatim without decoding.
        let originalData = try cacheFileNames.map {
            try fileAccess.readDataIfPresent(at: groupDirectory.appendingPathComponent($0))
        }
        try fileManager.createDirectory(at: backupDirectory, withIntermediateDirectories: true)
        if fileManager.fileExists(atPath: groupDirectory.path) {
            try fileManager.copyItem(at: groupDirectory, to: originalsDirectory)
        } else {
            try fileManager.createDirectory(at: originalsDirectory, withIntermediateDirectories: true)
        }
        // A backup must be verifiable before the first original is touched.
        for (index, name) in cacheFileNames.enumerated() {
            let copied = try fileAccess.readDataIfPresent(at: originalsDirectory.appendingPathComponent(name))
            guard copied == originalData[index] else { throw MovieCacheRecoveryPersistenceError.backupMismatch }
        }
        if let metadata {
            try fileAccess.writeDataAtomically(
                metadata, to: backupDirectory.appendingPathComponent("sync-metadata.data")
            )
        }
        var checkpoint = Checkpoint(
            version: 1, id: id, groupFolder: groupDirectory.lastPathComponent,
            createdAt: Date(),
            existingCacheFiles: cacheFileNames.enumerated().compactMap {
                originalData[$0.offset] == nil ? nil : $0.element
            },
            phase: .prepared
        )
        let encoder = JSONEncoder()
        try fileAccess.writeDataAtomically(
            encoder.encode(checkpoint), to: backupDirectory.appendingPathComponent("checkpoint.json")
        )
        try fileAccess.writeDataAtomically(encoder.encode(checkpoint), to: markerURL)

        do {
            try fileAccess.writeDataAtomically(watched, to: groupDirectory.appendingPathComponent(cacheFileNames[0]))
            try fileAccess.writeDataAtomically(backlog, to: groupDirectory.appendingPathComponent(cacheFileNames[1]))
            checkpoint.phase = .committed
            // Once this atomic marker exists a restart keeps both new files.
            // Sync tokens can only be committed by the caller after this returns.
            try fileAccess.writeDataAtomically(encoder.encode(checkpoint), to: markerURL)
        } catch {
            do {
                try restore(checkpoint, groupDirectory: groupDirectory, fileAccess: fileAccess)
            } catch let rollbackError {
                // Keep the prepared marker. Every subsequent movie access retries
                // rollback and refuses to write while it is still incomplete.
                throw MovieCacheRecoveryPersistenceError.rollbackFailed(rollbackError.localizedDescription)
            }
            throw error
        }
        // A committed marker is safe to retain if cleanup fails; it never
        // causes rollback or invalidates the completed pair of caches.
        try? fileAccess.removeDirectoryIfPresent(at: markerURL)
        return backupDirectory
    }

    static func recoverIfNeeded(
        groupDirectory: URL,
        fileAccess: any PersistenceFileAccess
    ) throws {
        let markerURL = groupDirectory.appendingPathComponent(markerFileName)
        guard let data = try fileAccess.readDataIfPresent(at: markerURL) else { return }
        let checkpoint: Checkpoint
        do {
            checkpoint = try JSONDecoder().decode(Checkpoint.self, from: data)
        } catch {
            throw MovieCacheRecoveryPersistenceError.invalidCheckpoint
        }
        guard checkpoint.version == 1,
              checkpoint.groupFolder == groupDirectory.lastPathComponent,
              Set(checkpoint.existingCacheFiles).isSubset(of: Set(cacheFileNames)) else {
            throw MovieCacheRecoveryPersistenceError.invalidCheckpoint
        }
        switch checkpoint.phase {
        case .prepared:
            try restore(checkpoint, groupDirectory: groupDirectory, fileAccess: fileAccess)
        case .committed:
            try? fileAccess.removeDirectoryIfPresent(at: markerURL)
        }
    }

    static func rollback(
        backupDirectory: URL,
        groupDirectory: URL,
        fileAccess: any PersistenceFileAccess
    ) throws {
        guard let data = try fileAccess.readDataIfPresent(
            at: backupDirectory.appendingPathComponent("checkpoint.json")
        ) else { throw MovieCacheRecoveryPersistenceError.missingBackup }
        var checkpoint = try JSONDecoder().decode(Checkpoint.self, from: data)
        let root = groupDirectory.deletingLastPathComponent().deletingLastPathComponent()
        let expectedBackup = root.appendingPathComponent("recovery-backups", isDirectory: true)
            .appendingPathComponent(groupDirectory.lastPathComponent, isDirectory: true)
            .appendingPathComponent(checkpoint.id.uuidString.lowercased(), isDirectory: true)
        guard checkpoint.version == 1,
              checkpoint.groupFolder == groupDirectory.lastPathComponent,
              Set(checkpoint.existingCacheFiles).isSubset(of: Set(cacheFileNames)),
              backupDirectory.standardizedFileURL == expectedBackup.standardizedFileURL else {
            throw MovieCacheRecoveryPersistenceError.invalidCheckpoint
        }
        checkpoint.phase = .prepared
        try fileAccess.writeDataAtomically(
            JSONEncoder().encode(checkpoint),
            to: groupDirectory.appendingPathComponent(markerFileName)
        )
        try restore(checkpoint, groupDirectory: groupDirectory, fileAccess: fileAccess)
    }

    private static func restore(
        _ checkpoint: Checkpoint,
        groupDirectory: URL,
        fileAccess: any PersistenceFileAccess
    ) throws {
        let root = groupDirectory.deletingLastPathComponent().deletingLastPathComponent()
        let originalsDirectory = root.appendingPathComponent("recovery-backups", isDirectory: true)
            .appendingPathComponent(checkpoint.groupFolder, isDirectory: true)
            .appendingPathComponent(checkpoint.id.uuidString.lowercased(), isDirectory: true)
            .appendingPathComponent("original", isDirectory: true)
        // Verify all required originals before restoring either of them.
        let originals: [Data?] = try cacheFileNames.map { name in
            guard checkpoint.existingCacheFiles.contains(name) else { return nil }
            guard let data = try fileAccess.readDataIfPresent(at: originalsDirectory.appendingPathComponent(name)) else {
                throw MovieCacheRecoveryPersistenceError.missingBackup
            }
            return data
        }
        for (index, name) in cacheFileNames.enumerated() {
            let target = groupDirectory.appendingPathComponent(name)
            if let data = originals[index] {
                try fileAccess.writeDataAtomically(data, to: target)
            } else {
                try fileAccess.removeDirectoryIfPresent(at: target)
            }
        }
        // A failed removal must block further writes; otherwise a later restart
        // could restore the old snapshot over newly accepted changes.
        try fileAccess.removeDirectoryIfPresent(at: groupDirectory.appendingPathComponent(markerFileName))
    }
}

nonisolated enum MovieCacheRecoveryPersistenceError: Error, LocalizedError {
    case backupMismatch
    case missingBackup
    case invalidCheckpoint
    case newerPendingWrites
    case rollbackFailed(String)

    var errorDescription: String? {
        switch self {
        case .backupMismatch:
            return "Die Sicherung der bisherigen Filmsammlung konnte nicht überprüft werden."
        case .missingBackup:
            return "Eine für die Wiederherstellung benötigte Sicherungsdatei fehlt. Die Filmsammlung bleibt gesperrt."
        case .invalidCheckpoint:
            return "Der Wiederherstellungscheckpoint ist nicht lesbar. Die Originaldateien bleiben erhalten."
        case .newerPendingWrites:
            return "Seit der Wiederherstellung wurden neue lokale Filmänderungen angenommen. Die ältere Sicherung wird nicht darübergeschrieben."
        case .rollbackFailed(let description):
            return "Die bisherigen Filmdateien konnten noch nicht vollständig wiederhergestellt werden: \(description)"
        }
    }
}
