import Foundation

/// This synchronous boundary is invoked exclusively on the draft disk queue.
nonisolated protocol RatingDraftFileAccess: Sendable {
    func readDataIfPresent(at url: URL) throws -> Data?
    func writeDataAtomically(_ data: Data, to url: URL) throws
    func removeFileIfPresent(at url: URL) throws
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
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try data.write(to: url, options: [.atomic])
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

    var errorDescription: String? {
        switch self {
        case .notLoaded: return "Der Entwurf konnte noch nicht geladen werden."
        case .unsupportedVersion: return "Dieser Entwurf stammt aus einer neueren App-Version und bleibt erhalten."
        case .identityMismatch: return "Die gespeicherte Entwurfszuordnung ist ungültig. Die Datei bleibt erhalten."
        case .invalidTimestamp: return "Der Änderungszeitpunkt des Entwurfs ist ungültig."
        }
    }
}
