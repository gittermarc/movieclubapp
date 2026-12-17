import Foundation
import Testing
@testable import filmfreaks

struct DiscoveryOriginDiskFixture {
    let now = Date(timeIntervalSince1970: 1_700_000_000)
    private let root: URL

    init() throws {
        try #require(DataSafetyRuntime.requiresIsolation)
        root = DataSafetyRuntime.makeIsolatedRoot(component: "discovery-origins")
    }

    func remove() {
        try? FileManager.default.removeItem(at: root)
    }

    func request(title: String) -> MovieDiscoveryRequest {
        let movie = Movie(id: MovieTasteClubFixture.id(42), title: title, year: "2020",
                          watchedDate: now, tmdbId: 42)
        return MovieDiscoveryRequest(existingWatched: [movie], existingBacklog: [],
            localWatchedKeys: ["Private watched"], localBacklogKeys: ["Private backlog"],
            regionCode: "DE")
    }

    func file(for request: MovieDiscoveryRequest) -> URL {
        let key = MovieDiscoveryCacheKey.cacheKey(kind: .personalizedRecommendations, request: request)
        return root.appendingPathComponent("TMDbMetadata", isDirectory: true).appendingPathComponent(key.fileName)
    }

    func payloadJSON(for request: MovieDiscoveryRequest) throws -> String {
        let bytes = try Data(contentsOf: file(for: request))
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let entry = try decoder.decode(TMDbMetadataCacheEntry.self, from: bytes)
        let payload = try #require(entry.payload)
        return String(decoding: payload, as: UTF8.self)
    }

    // Frozen PR01 JSON, independent of both current encoders. The old file store
    // even wrote a payload containing a local title on negative entries.
    func writeLegacy(negative: Bool, extra: String = "") throws -> Data {
        let results = negative ? "[]" : #"[{"id":70,"title":"Public old","vote_average":7}]"#
        let payload = """
        {"kind":"personalizedRecommendations","results":\(results),"seedTitle":"Private foreign",
         "generatedAt":"2023-11-14T22:13:20Z"\(extra)}
        """
        let expires = negative ? "2023-11-15T04:13:20Z" : "2023-11-15T22:13:20Z"
        let stale = negative ? "2023-11-15T22:13:20Z" : "2023-11-21T22:13:20Z"
        let envelope = """
        {"key":{"namespace":"discovery","profileName":"personalizedRecommendations","variant":"seeds-42"},
         "createdAt":"2023-11-14T22:13:20Z","expiresAt":"\(expires)","staleUntil":"\(stale)",
         "isNegative":\(negative),"payload":"\(Data(payload.utf8).base64EncodedString())"}
        """
        let bytes = Data(envelope.utf8)
        let url = file(for: request(title: "Private"))
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try bytes.write(to: url, options: .atomic)
        return bytes
    }

    private enum UnexpectedCall: Error { case network }

    func service(recommendations: @escaping (Int, Int) async throws -> TMDbSearchResponse) -> MovieDiscoveryService {
        let clock = now
        let dependencies = MovieDiscoveryService.Dependencies(
            fetchTrendingMovies: { _, _ in throw UnexpectedCall.network },
            fetchNowPlayingMovies: { _, _ in throw UnexpectedCall.network },
            fetchTopRatedMovies: { _ in throw UnexpectedCall.network },
            fetchPopularMovies: { _ in throw UnexpectedCall.network },
            fetchMovieRecommendations: recommendations,
            fetchMovieSimilar: { _, _ in throw UnexpectedCall.network },
            fetchDiscoverMoviesWithWatchProviders: { _, _, _, _ in throw UnexpectedCall.network },
            now: { clock })
        return MovieDiscoveryService(dependencies: dependencies,
                                     cacheStore: TMDbMetadataCacheFileStore(baseDirectory: root))
    }

    func cachedValue(_ request: MovieDiscoveryRequest) async throws -> MovieDiscoveryShelfValue {
        let reader = service { _, _ in
            Issue.record("A fresh file must satisfy this request.")
            throw UnexpectedCall.network
        }
        defer { withExtendedLifetime(reader) {} }
        let stream = await reader.events(request: request, kinds: [.personalizedRecommendations])
        var cached: MovieDiscoveryShelfValue?
        for await event in stream {
            if case .cached(let value, let revalidating) = event {
                #expect(!revalidating)
                cached = value
            }
        }
        return try #require(cached)
    }
}
