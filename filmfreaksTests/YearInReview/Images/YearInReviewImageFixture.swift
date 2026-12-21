import Foundation
internal import CoreGraphics
import Testing
@testable import filmfreaks

nonisolated struct YearInReviewImageFixture: Sendable {
    static let now = Date(timeIntervalSince1970: 1_800_000_000)
    let root: URL
    let images: ImageCacheStore
    let metadata: TMDbMetadataCacheFileStore
    let client: YearInReviewImageClient
    private let counter: YearInReviewImageLoadCounter
    private let directory: URL

    init() {
        let root = DataSafetyRuntime.makeIsolatedRoot(component: "year-in-review-images")
        let directory = root.appendingPathComponent("images", isDirectory: true)
        let counter = YearInReviewImageLoadCounter()
        let images = ImageCacheStore(directory: directory, source: .local { _ in
            await counter.record()
            throw URLError(.notConnectedToInternet)
        }, preparer: ImagePreparationWorker())
        let metadata = TMDbMetadataCacheFileStore(baseDirectory: root)
        self.root = root
        self.images = images
        self.metadata = metadata
        self.counter = counter
        self.directory = directory
        client = YearInReviewImageClient(images: images, metadata: metadata, now: { Self.now })
    }

    /// An independent local writer populates the actual disk key. The reader
    /// above has its own empty RAM and counts any unexpected byte requests.
    func seed(_ url: URL, bytes: Data = ImageArtworkTestSupport.png) async throws {
        let writer = ImageCacheStore(directory: directory, source: .local { _ in bytes },
                                     preparer: ImagePreparationWorker())
        _ = try await writer.data(for: url)
    }

    var loads: Int {
        get async { await counter.count }
    }

    func dispose() {
        try? FileManager.default.removeItem(at: root)
    }

    func keyURL(_ id: Int) -> URL {
        root.appendingPathComponent("TMDbMetadata", isDirectory: true)
            .appendingPathComponent(TMDbMetadataCacheKey.movieDetails(movieID: id).fileName)
    }

    func store(_ details: TMDbMovieDetails, key: Int = 17, age: TimeInterval = 0,
               negative: Bool = false) async {
        await metadata.write(details, for: .movieDetails(movieID: key), policy: .movieDetails,
                             now: Self.now.addingTimeInterval(-age), isNegative: negative)
    }

    func read(_ kind: YearInReviewImageKind, path: String? = nil, movieID: Int? = 17,
              castIDs: Set<Int> = []) async throws -> PreparedImageBitmap? {
        let spec = try #require(YearInReviewImageSpec(
            kind: kind, pointSize: CGSize(width: 64, height: 96), displayScale: 1
        ))
        let evidence = YearInReviewImageEvidence(filmID: UUID(), posterPath: path, tmdbID: movieID,
                                                 castIDs: castIDs)
        return try await client.load(evidence, spec)
    }
}

private actor YearInReviewImageLoadCounter {
    private(set) var count = 0
    func record() { count += 1 }
}
