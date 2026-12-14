#if DEBUG
import Foundation

@MainActor
final class PerformanceCaches {
    nonisolated enum Failure: Error {
        case invalidPreparation, unexpectedPass, invalidBitmap, invalidDetails, unexpectedSourceCalls
    }

    let imageClient: CachedImageClient
    let source: PerformanceCacheSource
    let metadata: TMDbMetadataRepository
    private let directory: URL
    private var marker: URL { directory.appendingPathComponent("prepared.json") }
    private enum Phase { case new, preparation, measuring, loaded, complete }
    private var phase = Phase.new
    private(set) var bitmaps: [PreparedImageBitmap] = []

    init(root: URL) {
        precondition(DataSafetyRuntime.requiresIsolation)
        let directory = root.appendingPathComponent("PerformanceCaches", isDirectory: true)
        self.directory = directory
        let source = PerformanceCacheSource(directory: directory.appendingPathComponent("Sources"),
                                             paths: PerformanceCollection.posterPaths)
        self.source = source
        let images = ImageCacheStore(directory: directory.appendingPathComponent("ImageCacheStore"),
            source: .local { try await source.image($0) })
        imageClient = CachedImageClient(store: images)
        metadata = TMDbMetadataRepository(dependencies: .init(
            fetchMovieDetails: { try await source.details($0) },
            fetchMovieWatchProviders: { _, _ in throw URLError(.unsupportedURL) },
            now: { Date(timeIntervalSince1970: 1_918_555_200) }
        ), cacheStore: TMDbMetadataCacheFileStore(baseDirectory: directory))
    }

    /// Only the unmeasured preparation launch creates sources or populates a cache.
    func prepare(disk: Bool) async throws {
        guard phase == .new else { throw Failure.unexpectedPass }
        phase = .preparation
        guard !FileManager.default.fileExists(atPath: directory.path) else {
            try validatePrepared(disk: disk)
            return
        }
        try await source.prepare()
        if disk {
            for key in source.posterKeys + source.probes {
                _ = try await imageClient.load(key, nil)
            }
            for id in source.movieIDs {
                _ = try await metadata.metadata(for: id, profile: .quickAdd)
            }
            try await verifyDisk()
        }
        try JSONEncoder().encode(Marker(version: PerformanceCollection.version, disk: disk))
            .write(to: marker, options: .atomic)
        try validatePrepared(disk: disk)
    }

    private func verifyDisk() async throws {
        // Even a failed best-effort write could leave the original store's RAM warm.
        let reopened = ImageCacheStore(directory: directory.appendingPathComponent("ImageCacheStore"),
            source: .local { _ in throw Failure.invalidPreparation })
        for key in source.posterKeys + source.probes {
            let bytes = try await reopened.data(for: key)
            guard !bytes.isEmpty else { throw Failure.invalidPreparation }
        }
        for id in source.movieIDs {
            guard let cached = await metadata.cachedMetadata(for: id, profile: .quickAdd),
                  cached.response.details.id == id, cached.freshness == .fresh else {
                throw Failure.invalidPreparation
            }
        }
    }

    private nonisolated struct Marker: Codable {
        let version: Int
        let disk: Bool
    }

    func validatePrepared(disk: Bool) throws {
        guard try isDiskPrepared() == disk else { throw Failure.invalidPreparation }
    }

    func begin(warm: Bool) throws -> Int {
        guard phase == (warm ? .loaded : .new) else { throw Failure.unexpectedPass }
        let disk = try isDiskPrepared()
        phase = .measuring
        return disk || warm ? 0 : source.probes.count
    }

    func finish(warm: Bool, images: [PreparedImageBitmap]) {
        bitmaps = warm ? [] : images
        phase = warm ? .complete : .loaded
    }

    private func isDiskPrepared() throws -> Bool {
        let record = try JSONDecoder().decode(Marker.self, from: Data(contentsOf: marker))
        guard record.version == PerformanceCollection.version else { throw Failure.invalidPreparation }
        return record.disk
    }
}
#endif
