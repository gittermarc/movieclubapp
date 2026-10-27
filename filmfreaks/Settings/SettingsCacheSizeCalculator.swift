//
//  SettingsCacheSizeCalculator.swift
//  filmfreaks
//

import Foundation

/// Synchronous reader; production callers execute it only through SettingsCacheSizeWorker.
nonisolated struct SettingsCacheSizeCalculator: Sendable {
    private let cachesDirectory: URL?
    private let readDirectory: @Sendable (URL) -> SettingsCacheMeasurement

    static var defaultCachesDirectory: URL? {
        DataSafetyRuntime.requiresIsolation
            ? DataSafetyRuntime.processRoot
            : FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first
    }

    init(
        fileManager: FileManager = .default,
        cachesDirectory: URL? = SettingsCacheSizeCalculator.defaultCachesDirectory
    ) {
        self.cachesDirectory = cachesDirectory
        self.readDirectory = { Self.measureDirectory($0, fileManager: fileManager) }
    }

    init(
        cachesDirectory: URL?,
        readDirectory: @escaping @Sendable (URL) -> SettingsCacheMeasurement
    ) {
        self.cachesDirectory = cachesDirectory
        self.readDirectory = readDirectory
    }

    func measure() -> SettingsCacheMeasurement {
        guard cachesDirectory != nil else { return .failed }
        let image = measurement(in: "ImageCacheStore")
        let metadata = measurement(in: "TMDbMetadata")
        let failedReads = image.failedReads + metadata.failedReads
        let total = image.bytes.addingReportingOverflow(metadata.bytes)
        guard !total.overflow else {
            return SettingsCacheMeasurement(bytes: 0, status: .failed, failedReads: failedReads + 1)
        }
        let status: SettingsCacheMeasurement.Status
        if image.status == .complete && metadata.status == .complete {
            status = .complete
        } else if image.status == .failed && metadata.status == .failed {
            status = .failed
        } else {
            status = .partial
        }
        return SettingsCacheMeasurement(
            bytes: total.partialValue,
            status: status,
            failedReads: failedReads
        )
    }

    // Preserve the existing synchronous byte helpers for their isolated callers/tests.
    func totalLocalCacheBytes() -> Int { measure().bytes }
    func imageCacheBytes() -> Int { measurement(in: "ImageCacheStore").bytes }
    func tmdbMetadataCacheBytes() -> Int { measurement(in: "TMDbMetadata").bytes }

    private func measurement(in name: String) -> SettingsCacheMeasurement {
        guard let cachesDirectory else { return .failed }
        return readDirectory(cachesDirectory.appendingPathComponent(name, isDirectory: true))
    }

    private static func measureDirectory(
        _ directory: URL,
        fileManager: FileManager
    ) -> SettingsCacheMeasurement {
        do {
            let values = try directory.resourceValues(forKeys: [.isDirectoryKey, .isSymbolicLinkKey])
            guard values.isDirectory == true, values.isSymbolicLink != true else { return .failed }
        } catch {
            let failure = error as NSError
            if (failure.domain == NSCocoaErrorDomain && failure.code == NSFileReadNoSuchFileError)
                || (failure.domain == NSPOSIXErrorDomain && failure.code == ENOENT) {
                return .complete(bytes: 0)
            }
            return .failed
        }

        let keys: Set<URLResourceKey> = [.isRegularFileKey, .isSymbolicLinkKey, .fileSizeKey]
        var failedReads = 0
        guard let enumerator = fileManager.enumerator(
            at: directory,
            includingPropertiesForKeys: Array(keys),
            options: [.skipsHiddenFiles],
            errorHandler: { _, _ in
                failedReads += 1
                return true
            }
        ) else { return .failed }

        var bytes = 0
        var successfulEntries = 0
        while let element = enumerator.nextObject() {
            guard let url = element as? URL else {
                failedReads += 1
                continue
            }
            do {
                let values = try url.resourceValues(forKeys: keys)
                guard let isRegular = values.isRegularFile else {
                    failedReads += 1
                    continue
                }
                guard isRegular, values.isSymbolicLink != true else {
                    successfulEntries += 1
                    continue
                }
                guard let size = values.fileSize, size >= 0 else {
                    failedReads += 1
                    continue
                }
                let addition = bytes.addingReportingOverflow(size)
                guard !addition.overflow else {
                    failedReads += 1
                    continue
                }
                successfulEntries += 1
                bytes = addition.partialValue
            } catch {
                failedReads += 1
            }
        }
        return SettingsCacheMeasurement(
            bytes: bytes,
            status: failedReads == 0 ? .complete : (successfulEntries == 0 ? .failed : .partial),
            failedReads: failedReads
        )
    }
}
