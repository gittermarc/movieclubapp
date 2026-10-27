import Foundation
import Testing
@testable import filmfreaks

struct SettingsCacheMeasurementTests {
    @Test func missingDirectoriesAreCompleteZeroAndAreNotCreated() throws {
        let root = try makeRoot()
        defer { try? FileManager.default.removeItem(at: root) }
        let result = SettingsCacheSizeCalculator(cachesDirectory: root).measure()
        #expect(result == .complete(bytes: 0))
        #expect(try FileManager.default.contentsOfDirectory(atPath: root.path).isEmpty)
    }

    @Test func unavailableRootIsFailedRatherThanEmpty() {
        let calculator = SettingsCacheSizeCalculator(cachesDirectory: nil, readDirectory: { _ in
            Issue.record("An unresolved cache root must not call a reader")
            return .complete(bytes: 0)
        })
        #expect(calculator.measure() == .failed)
    }

    @Test func partialReadRetainsKnownBytesAndFailureStatus() throws {
        let root = try makeRoot()
        defer { try? FileManager.default.removeItem(at: root) }
        let calculator = SettingsCacheSizeCalculator(cachesDirectory: root, readDirectory: { directory in
            if directory.lastPathComponent == "ImageCacheStore" {
                return SettingsCacheMeasurement(bytes: 12, status: .partial, failedReads: 2)
            }
            #expect(directory.lastPathComponent == "TMDbMetadata")
            return .complete(bytes: 8)
        })
        #expect(calculator.measure() == SettingsCacheMeasurement(bytes: 20, status: .partial, failedReads: 2))
    }

    @Test func failedDirectoryAndKnownEmptyDirectoryRemainPartial() throws {
        let root = try makeRoot()
        defer { try? FileManager.default.removeItem(at: root) }
        let calculator = SettingsCacheSizeCalculator(cachesDirectory: root, readDirectory: { directory in
            directory.lastPathComponent == "ImageCacheStore" ? .failed : .complete(bytes: 0)
        })
        #expect(calculator.measure() == SettingsCacheMeasurement(bytes: 0, status: .partial, failedReads: 1))
    }

    @Test func bothFailedDirectoriesAreFailedRatherThanCompleteZero() throws {
        let root = try makeRoot()
        defer { try? FileManager.default.removeItem(at: root) }
        let calculator = SettingsCacheSizeCalculator(cachesDirectory: root, readDirectory: { _ in .failed })
        #expect(calculator.measure() == SettingsCacheMeasurement(bytes: 0, status: .failed, failedReads: 2))
    }

    @Test func unrepresentableCombinedByteCountIsFailedRatherThanWrapping() throws {
        let root = try makeRoot()
        defer { try? FileManager.default.removeItem(at: root) }
        let calculator = SettingsCacheSizeCalculator(cachesDirectory: root, readDirectory: { _ in
            .complete(bytes: Int.max)
        })
        #expect(calculator.measure() == .failed)
    }

    @Test func actualInvalidCachePathRetainsOtherDirectoryBytes() throws {
        let root = try makeRoot()
        defer { try? FileManager.default.removeItem(at: root) }
        // A regular file at the cache-directory path is a real read failure, not missing data.
        try Data([1]).write(to: root.appendingPathComponent("ImageCacheStore"))
        let metadata = root.appendingPathComponent("TMDbMetadata", isDirectory: true)
        try FileManager.default.createDirectory(at: metadata, withIntermediateDirectories: true)
        try Data(repeating: 2, count: 8).write(to: metadata.appendingPathComponent("metadata.json"))
        let result = SettingsCacheSizeCalculator(cachesDirectory: root).measure()
        #expect(result.bytes == 8)
        #expect(result.status == .partial)
        #expect(result.failedReads == 1)
    }

    @Test func onlyRegularNonhiddenCacheFilesAreMeasuredAndAllOtherBytesStayIdentical() throws {
        let root = try makeRoot()
        defer { try? FileManager.default.removeItem(at: root) }
        let manager = FileManager.default
        let image = root.appendingPathComponent("ImageCacheStore", isDirectory: true)
        let nested = image.appendingPathComponent("nested", isDirectory: true)
        let metadata = root.appendingPathComponent("TMDbMetadata", isDirectory: true)
        try manager.createDirectory(at: nested, withIntermediateDirectories: true)
        try manager.createDirectory(at: metadata, withIntermediateDirectories: true)
        try Data(repeating: 1, count: 12).write(to: nested.appendingPathComponent("cover.img"))
        try Data(repeating: 2, count: 8).write(to: metadata.appendingPathComponent("metadata.json"))
        let protectedPaths = [
            "AvatarOriginals/original.jpg", "Movies/movies.json", "Ratings/ratings.json",
            "RatingDrafts/draft.json", "Journals/save.json", "ImageCacheStore/.hidden.img",
            "TMDbMetadata/.hidden/secret.json"
        ]
        let protectedBytes = Data([3, 1, 4, 1, 5, 9])
        for path in protectedPaths {
            let url = root.appendingPathComponent(path)
            try manager.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try protectedBytes.write(to: url)
        }
        try manager.createSymbolicLink(
            at: image.appendingPathComponent("external-link.img"),
            withDestinationURL: root.appendingPathComponent("AvatarOriginals/original.jpg")
        )

        let result = SettingsCacheSizeCalculator(cachesDirectory: root).measure()
        #expect(result == .complete(bytes: 20))
        for path in protectedPaths {
            #expect(try Data(contentsOf: root.appendingPathComponent(path)) == protectedBytes)
        }
    }

    private func makeRoot() throws -> URL {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("settings-cache-measurement-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        return root
    }
}
