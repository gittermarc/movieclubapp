import Foundation
@testable import filmfreaks

@MainActor
final class OptionalTailCreditsProbe {
    var instant = Date(timeIntervalSince1970: 10_000)
    var allowed = true
    private(set) var requests: [Int] = []
    private var held: [Int: CheckedContinuation<TMDbCredits, Error>] = [:]

    func fetch(_ id: Int) async throws -> TMDbCredits {
        requests.append(id)
        let index = requests.count
        return try await withCheckedThrowingContinuation { held[index] = $0 }
    }

    func finish(_ index: Int, credits: TMDbCredits? = nil, error: Error? = nil) {
        let continuation = held.removeValue(forKey: index)
        if let error { continuation?.resume(throwing: error) }
        else { continuation?.resume(returning: credits ?? Self.credits) }
    }

    func releaseAll() {
        let continuations = Array(held.values)
        held.removeAll()
        for continuation in continuations { continuation.resume(throwing: CancellationError()) }
    }

    static var credits: TMDbCredits {
        TMDbCredits(cast: [TMDbCast(id: 100, name: "Current actor", popularity: 9,
                                  character: nil, profile_path: nil)], crew: [])
    }
}

@MainActor
final class OptionalTailCloudLoader: MovieStoreCloudLoading, MovieCacheRecoveryLoading {
    var movie: Movie
    var holdMovies = false
    var ratingsError: Error?
    var entries: [CloudMovieEntry]?
    private(set) var movieReads = 0
    private(set) var ratingReads = 0
    private(set) var commits = 0
    private var continuation: CheckedContinuation<MovieStoreCloudMovieSnapshot, Error>?

    init(movie: Movie) { self.movie = movie }
    var snapshot: MovieStoreCloudMovieSnapshot {
        .init(entries: entries ?? [CloudMovieEntry(movie: movie, isBacklog: false)],
              deletedMovieIDs: [], isFullSnapshot: true)
    }
    func mode(forGroupId groupId: String?) throws -> MovieStoreCloudMode { .legacy }
    func fetchMovies(forGroupId groupId: String?) async throws -> MovieStoreCloudMovieSnapshot {
        movieReads += 1
        if holdMovies { return try await withCheckedThrowingContinuation { continuation = $0 } }
        return snapshot
    }
    func fetchRatings(forGroupId groupId: String?, movieIds: [UUID]) async throws -> MovieStoreCloudRatingSnapshot {
        ratingReads += 1
        if let ratingsError { throw ratingsError }
        return .init(ratingsByMovieId: [movie.id: movie.ratings], deletedKeys: [], isFullSnapshot: true)
    }
    func uploadInitialMovies(_ entries: [CloudMovieEntry], forGroupId groupId: String?) async throws {}
    func commitBaseline(forGroupId groupId: String?) { commits += 1 }
    func finishMovies() {
        let waiting = continuation
        continuation = nil
        waiting?.resume(returning: snapshot)
    }
    func cancelPending() {
        let waiting = continuation
        continuation = nil
        waiting?.resume(throwing: CancellationError())
    }
    func fetchFullSnapshot(forGroupId groupId: String?) async throws -> MovieCacheRecoverySnapshot {
        .init(entries: snapshot.entries,
              ratings: .init(ratingsByMovieId: [movie.id: movie.ratings], deletedKeys: [], isFullSnapshot: true))
    }
}

@MainActor
final class OptionalTailFixture {
    let resources = DataSafetyResources(component: "optional-tail")
    let probe = OptionalTailCreditsProbe()
    let files = PersistenceCheckpointTestFileAccess()
    let journal: MovieCloudDirtyJournal
    let loader: OptionalTailCloudLoader
    let service: OptionalMovieMetadataService
    let store: MovieStore
    let original: Movie
    init(eligibleAtInit: Bool = true, automatic: Bool = false, isBacklog: Bool = false) throws {
        let original = Movie(title: "Legacy", year: "1999", tmdbId: eligibleAtInit ? 42 : nil,
                             cast: [CastMember(personId: -1, name: "Legacy name")])
        self.original = original
        loader = OptionalTailCloudLoader(movie: original)
        journal = MovieCloudDirtyJournal(rootURL: resources.rootURL, fileAccess: files)
        resources.defaults.set("tail-a", forKey: GroupScopedStorage.UserDefaultsKey.currentGroupId)
        try resources.persistence.saveMoviesImmediately(isBacklog ? [] : [original], groupId: "tail-a")
        try resources.persistence.saveBacklogMoviesImmediately(isBacklog ? [original] : [], groupId: "tail-a")
        let probe = probe
        service = OptionalMovieMetadataService(
            transport: .init(credits: { try await probe.fetch($0) }, details: { _ in throw CancellationError() }),
            now: { probe.instant }
        )
        store = MovieStore(useCloud: false, dependencies: MovieStoreDependencies(
            persistence: resources.persistence, defaults: resources.defaults, movieJournal: journal,
            cloudLoader: loader, recoveryLoader: loader, networkIsAvailable: { false },
            automaticallyStartCloudSync: false, automaticallyLoadInitialCloudData: false,
            optionalMetadataService: service, automaticallyEnrichMovieMetadata: automatic,
            optionalMetadataIsAllowed: { probe.allowed }, optionalMetadataSeedSink: { _, _ in }
        ))
    }

    func cleanup() {
        store.invalidateOptionalMovieMetadata()
        probe.releaseAll()
        loader.cancelPending()
        files.failWrites = false
        try? resources.dispose()
    }
}
