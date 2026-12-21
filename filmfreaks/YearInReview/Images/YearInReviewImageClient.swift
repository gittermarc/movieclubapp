import Foundation

/// Like CachedImageClient, but local reads can only deliver prepared pixels.
/// A miss is a normal result and cannot trigger the live client's loader.
nonisolated struct YearInReviewImageClient: Sendable {
    typealias Load = @Sendable (YearInReviewImageEvidence, YearInReviewImageSpec) async throws -> PreparedImageBitmap?
    let load: Load

    static let empty = Self { _, _ in nil }

    // Installing the dependency in the live shell does not resolve any cache.
    // Check isolation again on every call, before touching the lazy property.
    static let production = Self { evidence, spec in
        try Task.checkCancellation()
        guard DataSafetyRuntime.allowsLiveServices else { return nil }
        return try await Self.applicationCaches.load(evidence, spec)
    }

    private static let applicationCaches = Self(images: .shared, metadata: TMDbMetadataCacheFileStore())

    init(load: @escaping Load) {
        self.load = load
    }

    init(images: ImageCacheStore, metadata: TMDbMetadataCacheFileStore,
         now: @escaping @Sendable () -> Date = { Date() }) {
        let reader = YearInReviewImageReader(images: images, metadata: metadata, now: now)
        load = { evidence, spec in try await reader.read(evidence, spec: spec) }
    }
}

private nonisolated struct YearInReviewImageReader: Sendable {
    let images: ImageCacheStore
    let metadata: TMDbMetadataCacheFileStore
    let now: @Sendable () -> Date

    @concurrent
    func read(_ evidence: YearInReviewImageEvidence,
              spec: YearInReviewImageSpec) async throws -> PreparedImageBitmap? {
        try Task.checkCancellation()
        if case .portrait(let personID) = spec.kind, !evidence.castIDs.contains(personID) { return nil }
        let epoch = try await images.localReadEpoch()
        if spec.kind == .poster, let path = evidence.posterPath {
            let poster = try await images.localPreparedImage(
                for: spec.posterURLs(path: path), target: spec.target, expectedEpoch: epoch
            )
            if let poster { return poster }
            guard try await images.localReadEpoch() == epoch else { throw CancellationError() }
        }

        guard let id = evidence.tmdbID, id > 0 else { return nil }
        try Task.checkCancellation()
        let details = try await metadata.reviewImageDetails(movieID: id, now: now(), source: images.source)
        try Task.checkCancellation()
        guard let details else { return nil }

        let urls = try spec.detailURLs(details, excludingPoster: evidence.posterPath)
        guard !urls.isEmpty else { return nil }
        return try await images.localPreparedImage(for: urls, target: spec.target, expectedEpoch: epoch)
    }
}

private extension TMDbMetadataCacheFileStore {
    /// Recheck in the file actor, including when a queued reader was cancelled
    /// or the process switched to isolation after the image cache check.
    func reviewImageDetails(movieID: Int, now: Date, source: ImageDataSource) throws -> TMDbMovieDetails? {
        try Task.checkCancellation()
        try source.checkAccess()
        guard let read = try? readRetainingBytes(
            TMDbMovieDetails.self, for: .movieDetails(movieID: movieID), now: now
        ), read.freshness.isUsable, !read.entry.isNegative, read.entry.createdAt <= now,
           let details = read.payload, details.id == movieID else { return nil }
        return details
    }
}
