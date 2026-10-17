import Foundation

/// Throws for every I/O failure; only an actually absent file represents a new journal.
@MainActor
protocol RatingJournalFileSystem {
    func fileExists(at url: URL) throws -> Bool
    func read(at url: URL) throws -> Data
    func writeAtomically(_ data: Data, to url: URL) throws
    func contentsOfDirectory(at url: URL) throws -> [URL]
}

extension RatingJournalFileSystem {
    func contentsOfDirectory(at url: URL) throws -> [URL] { [] }
}

@MainActor
struct FoundationRatingJournalFileSystem: RatingJournalFileSystem {
    private let fileManager: FileManager

    init(fileManager: FileManager = .default) {
        self.fileManager = fileManager
    }

    func fileExists(at url: URL) throws -> Bool {
        do {
            _ = try fileManager.attributesOfItem(atPath: url.path)
            return true
        } catch let error as CocoaError where error.code == .fileReadNoSuchFile {
            return false
        } catch let error as CocoaError where error.code == .fileNoSuchFile {
            return false
        }
    }

    func read(at url: URL) throws -> Data {
        try Data(contentsOf: url)
    }

    func contentsOfDirectory(at url: URL) throws -> [URL] {
        try fileManager.contentsOfDirectory(at: url, includingPropertiesForKeys: nil, options: [.skipsHiddenFiles])
    }

    func writeAtomically(_ data: Data, to url: URL) throws {
        try fileManager.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try data.write(to: url, options: [.atomic])
    }
}
