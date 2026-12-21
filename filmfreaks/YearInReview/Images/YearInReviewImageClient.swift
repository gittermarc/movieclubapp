import Foundation

/// A verified public artwork key can accompany a local miss. It stays in the
/// image pipeline. Neither a URL nor a TMDb identifier travels into the view.
nonisolated struct YearInReviewImageLookup: Sendable {
    let bitmap: PreparedImageBitmap?
    let missingPoster: String?

    init(_ bitmap: PreparedImageBitmap? = nil, poster: String? = nil) {
        self.bitmap = bitmap
        missingPoster = bitmap == nil ? YearInReviewImagePath.checked(poster) : nil
    }
}

nonisolated struct YearInReviewImageClient: Sendable {
    typealias Load = @Sendable (YearInReviewImageEvidence, YearInReviewImageSpec) async throws -> PreparedImageBitmap?
    typealias Lookup = @Sendable (YearInReviewImageEvidence, YearInReviewImageSpec) async throws -> YearInReviewImageLookup
    typealias PosterLoad = @Sendable (URL, ImagePixelSize) async throws -> PreparedImageBitmap
    let lookup: Lookup
    let supportsLocalPosters: Bool
    private let posterLoader: PosterLoad?
    var supportsPosterRequests: Bool { posterLoader != nil }

    static let empty = Self()

    private init() {
        lookup = { _, _ in YearInReviewImageLookup() }
        supportsLocalPosters = false
        posterLoader = nil
    }

    // Both live dependencies stay lazy, including in an isolated host. A
    // locally missing image never falls through to the regular download path.
    static let production = Self(lookup: { evidence, spec in
        try Task.checkCancellation()
        guard DataSafetyRuntime.allowsLiveServices else { return YearInReviewImageLookup() }
        return try await Self.applicationCaches.lookup(evidence, spec)
    }, posterLoader: { url, target in
        try Task.checkCancellation()
        guard DataSafetyRuntime.allowsLiveServices else { throw DataSafetyIsolationError.liveServiceDisabled }
        let result = try await CachedImageClient.live.load(url, target)
        try Task.checkCancellation()
        guard DataSafetyRuntime.allowsLiveServices, case .bitmap(let bitmap) = result else {
            throw CancellationError()
        }
        return bitmap
    })

    private static let applicationCaches = Self(images: .shared, metadata: TMDbMetadataCacheFileStore())

    private init(lookup: @escaping Lookup, posterLoader: @escaping PosterLoad) {
        self.lookup = lookup
        supportsLocalPosters = true
        self.posterLoader = posterLoader
    }

    init(load: @escaping Load) {
        self.init(load: load, posterLoader: nil)
    }

    init(load: @escaping Load, posterLoader: PosterLoad?) {
        supportsLocalPosters = true
        self.lookup = { evidence, spec in
            let bitmap = try await load(evidence, spec)
            return YearInReviewImageLookup(bitmap, poster: spec.kind == .poster ? evidence.posterPath : nil)
        }
        self.posterLoader = posterLoader
    }

    init(images: ImageCacheStore, metadata: TMDbMetadataCacheFileStore,
         now: @escaping @Sendable () -> Date = { Date() }) {
        let reader = YearInReviewImageReader(images: images, metadata: metadata, now: now)
        supportsLocalPosters = true
        lookup = { evidence, spec in try await reader.read(evidence, spec: spec) }
        posterLoader = nil
    }

    func load(_ evidence: YearInReviewImageEvidence, _ spec: YearInReviewImageSpec) async throws -> PreparedImageBitmap? {
        try await lookup(evidence, spec).bitmap
    }

    /// The request type only admits known size-specific TMDb poster URLs.
    func download(_ request: YearInReviewPosterDownload) async throws -> PreparedImageBitmap {
        try Task.checkCancellation()
        guard let posterLoader else { throw CancellationError() }
        return try await posterLoader(request.url, request.target)
    }
}
