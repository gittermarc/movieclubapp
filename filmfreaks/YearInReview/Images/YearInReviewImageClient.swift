import Foundation

/// A verified public artwork key can accompany a local miss. It stays in the
/// image pipeline. The UI can request the IDs required for an explicit lookup.
nonisolated struct YearInReviewImageLookup: Sendable {
    let bitmap: PreparedImageBitmap?
    let missingPoster: String?
    let portrait: YearInReviewPortraitSource?

    init(_ bitmap: PreparedImageBitmap? = nil, poster: String? = nil,
         portrait: YearInReviewPortraitSource? = nil) {
        self.bitmap = bitmap
        missingPoster = bitmap == nil ? YearInReviewImagePath.checked(poster) : nil
        self.portrait = bitmap == nil ? portrait : nil
    }
}

/// A conditional picture key. Only the ID and the path leave the adapter.
nonisolated struct YearInReviewPortraitSource: Sendable {
    let id: Int?
    let path: String?
}

nonisolated struct YearInReviewImageClient: Sendable {
    typealias Load = @Sendable (YearInReviewImageEvidence, YearInReviewImageSpec) async throws -> PreparedImageBitmap?
    typealias Lookup = @Sendable (YearInReviewImageEvidence, YearInReviewImageSpec) async throws -> YearInReviewImageLookup
    typealias PosterLoad = @Sendable (URL, ImagePixelSize) async throws -> PreparedImageBitmap
    typealias PersonLoad = @Sendable (Int) async throws -> YearInReviewPortraitSource?
    let lookup: Lookup
    let supportsLocalPosters: Bool
    private let posterLoader: PosterLoad?
    private let personLoader: PersonLoad?
    var supportsPosterRequests: Bool { posterLoader != nil }
    var supportsPersonRequests: Bool { personLoader != nil && posterLoader != nil }

    static let empty = Self()

    private init() {
        lookup = { _, _ in YearInReviewImageLookup() }
        supportsLocalPosters = false
        posterLoader = nil
        personLoader = nil
    }

    // All live dependencies stay lazy, including in an isolated host. A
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
    }, personLoader: { id in
        try Task.checkCancellation()
        guard DataSafetyRuntime.allowsLiveServices else { throw DataSafetyIsolationError.liveServiceDisabled }
        guard id > 0 else { return nil }
        let person = try await TMDbAPI.shared.fetchPersonDetails(id: id)
        try Task.checkCancellation()
        guard DataSafetyRuntime.allowsLiveServices, person.id == id else { return nil }
        return YearInReviewPortraitSource(id: person.id, path: person.profile_path)
    })

    private static let applicationCaches = Self(images: .shared, metadata: TMDbMetadataCacheFileStore())

    init(lookup: @escaping Lookup, posterLoader: @escaping PosterLoad, personLoader: @escaping PersonLoad) {
        self.lookup = lookup
        supportsLocalPosters = true
        self.posterLoader = posterLoader
        self.personLoader = personLoader
    }

    init(load: @escaping Load) {
        self.init(load: load, posterLoader: nil)
    }

    init(load: @escaping Load, posterLoader: PosterLoad?, personLoader: PersonLoad? = nil) {
        supportsLocalPosters = true
        self.lookup = { evidence, spec in
            let bitmap = try await load(evidence, spec)
            return YearInReviewImageLookup(bitmap, poster: spec.kind == .poster ? evidence.posterPath : nil)
        }
        self.posterLoader = posterLoader
        self.personLoader = personLoader
    }

    init(images: ImageCacheStore, metadata: TMDbMetadataCacheFileStore,
         now: @escaping @Sendable () -> Date = { Date() }) {
        let reader = YearInReviewImageReader(images: images, metadata: metadata, now: now)
        supportsLocalPosters = true
        lookup = { evidence, spec in try await reader.read(evidence, spec: spec) }
        posterLoader = nil
        personLoader = nil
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

    @concurrent
    func profilePath(for id: Int) async throws -> String? {
        try Task.checkCancellation()
        guard id > 0, let personLoader, let answer = try await personLoader(id),
              answer.id == id else { return nil }
        try Task.checkCancellation()
        return YearInReviewImagePath.checked(answer.path)
    }

    func portrait(path: String, spec: YearInReviewImageSpec) async throws -> PreparedImageBitmap {
        try Task.checkCancellation()
        guard let posterLoader, let url = spec.portraitURLs(path: path).first else { throw CancellationError() }
        return try await posterLoader(url, spec.target)
    }
}
