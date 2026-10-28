import Foundation

/// Synchronous IO is called only inside ImageCacheStore's uninterrupted actor turn.
nonisolated protocol ImageCacheDiskAccess: Sendable {
    func createDirectory(at directory: URL) throws
    func inventory(in directory: URL) throws -> [ImageCacheDiskEntry]
    func entry(at file: URL) throws -> ImageCacheDiskEntry?
    func read(from file: URL) throws -> Data
    func write(_ data: Data, to file: URL) throws
    func touch(_ file: URL, at date: Date) throws
    func remove(_ file: URL) throws
}

nonisolated struct ImageCacheDiskEntry: Sendable {
    let file: URL
    let bytes: Int
    let date: Date
}

nonisolated struct LiveImageCacheDiskAccess: ImageCacheDiskAccess {
    func createDirectory(at directory: URL) throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    }

    func inventory(in directory: URL) throws -> [ImageCacheDiskEntry] {
        let files = try FileManager.default.contentsOfDirectory(at: directory,
            includingPropertiesForKeys: nil,
            options: [.skipsHiddenFiles])
        // Any attribute error makes this inventory unavailable, never a false zero.
        return try files.compactMap { try entry(at: $0) }
    }

    func entry(at file: URL) throws -> ImageCacheDiskEntry? {
        do {
            var freshFile = file
            freshFile.removeAllCachedResourceValues()
            let values = try freshFile.resourceValues(forKeys: [.isRegularFileKey, .isSymbolicLinkKey,
                                                               .fileSizeKey, .contentModificationDateKey])
            guard values.isRegularFile == true, values.isSymbolicLink != true else { return nil }
            guard let size = values.fileSize else { throw CocoaError(.fileReadUnknown) }
            return ImageCacheDiskEntry(file: file, bytes: max(0, size),
                                       date: values.contentModificationDate ?? .distantPast)
        } catch let error as CocoaError where error.code == .fileReadNoSuchFile || error.code == .fileNoSuchFile {
            return nil
        }
    }

    func read(from file: URL) throws -> Data {
        try Data(contentsOf: file, options: [.mappedIfSafe])
    }

    func write(_ data: Data, to file: URL) throws {
        try data.write(to: file, options: [.atomic])
    }

    func touch(_ file: URL, at date: Date) throws {
        try FileManager.default.setAttributes([.modificationDate: date], ofItemAtPath: file.path)
    }

    func remove(_ file: URL) throws {
        try FileManager.default.removeItem(at: file)
    }
}
