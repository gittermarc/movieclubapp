import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieDiscoveryServiceProgressTests {
    @Test func persistedFreshStaleNegativeExpiredAndInvalidRowsFollowTheExistingPolicyIndependently() async throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("discovery-progress-\(UUID())")
        defer { try? FileManager.default.removeItem(at: root) }
        let cache = TMDbMetadataCacheFileStore(baseDirectory: root)
        let source = MovieDiscoveryLoaderTestSource()
        defer { source.finishAll() }
        let request = MovieDiscoveryRequest(existingWatched: [], existingBacklog: [], localWatchedKeys: [],
            localBacklogKeys: [], regionCode: "DE", preferredProviderIDs: [8])
        for (kind, age, negative) in [(MovieDiscoveryShelfKind.trending, 0.0, false),
                                     (.topRated, 2 * 86_400.0, false),
                                     (.nowPlaying, 8 * 86_400.0, false), (.popular, 0.0, true)] {
            await cache.write(source.stored(kind, ids: [10]).response,
                for: MovieDiscoveryCacheKey.cacheKey(kind: kind, request: request),
                policy: negative ? .negativeRecommendations : .recommendations,
                now: source.date.addingTimeInterval(-age), isNegative: negative)
        }
        // Decodable but unusable: the payload belongs to another kind.
        await cache.write(source.stored(.popular, ids: [99]).response,
            for: MovieDiscoveryCacheKey.cacheKey(kind: .preferredProviders, request: request),
            policy: .recommendations, now: source.date)
        let service = service(source, request: request, cache: cache)
        defer { withExtendedLifetime(service) {} }
        let recorder = MovieDiscoveryEventRecorder()
        let stream = await service.events(request: request,
            kinds: [.preferredProviders, .trending, .topRated, .nowPlaying, .popular])
        let consumer = Task { await recorder.consume(stream) }
        defer { consumer.cancel() }
        try await dataSafetyEventually("Usable disk cache must be delivered before either network response.") {
            source.calls.count == 2 && recorder.value(.trending) != nil
                && recorder.value(.topRated) != nil && recorder.value(.popular) != nil
        }
        #expect(!recorder.finished)
        #expect(recorder.value(.trending)?.shelf.freshness == .fresh)
        #expect(recorder.value(.topRated)?.shelf.freshness == .stale)
        #expect(recorder.value(.popular)?.shelf.results.isEmpty == true)
        #expect(recorder.value(.popular)?.freshUntil == source.date.addingTimeInterval(6 * 3_600))
        #expect(recorder.value(.nowPlaying) == nil)
        #expect(recorder.value(.preferredProviders) == nil)
        #expect(Set(source.calls.map(\.kind)) == [.preferredProviders, .topRated])
        let topRated = try #require(source.calls.firstIndex { $0.kind == .topRated })
        let providers = try #require(source.calls.firstIndex { $0.kind == .preferredProviders })
        source.resolve(topRated, result: .failure(MovieDiscoveryShelfFailure(message: "Lokaler Fehler")))
        try await dataSafetyEventually("An expired row must fetch after a slot is released.") { source.calls.count == 3 }
        #expect(source.calls[2].kind == .nowPlaying)
        source.resolve(2, result: .success(source.stored(.nowPlaying, ids: [30])))
        source.resolve(providers, result: .failure(MovieDiscoveryShelfFailure(message: "Lokaler Fehler")))
        await consumer.value
        #expect(recorder.value(.topRated)?.shelf.results.map(\.id) == [10])
        #expect(recorder.value(.nowPlaying)?.shelf.results.map(\.id) == [30])
        #expect(source.calls.count == 3 && source.peak == 2)
        #expect(recorder.events.contains {
            if case .failed(.topRated, _, let fallback) = $0 { return fallback != nil }
            return false
        })
    }

    @Test func staleNegativeCacheRevalidatesAndMissingCacheFetchesWithoutChangingThePayloadFormat() async throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("discovery-negative-\(UUID())")
        defer { try? FileManager.default.removeItem(at: root) }
        let cache = TMDbMetadataCacheFileStore(baseDirectory: root)
        let source = MovieDiscoveryLoaderTestSource()
        defer { source.finishAll() }
        let request = source.request()
        let key = MovieDiscoveryCacheKey.cacheKey(kind: .popular, request: request)
        await cache.write(source.stored(.popular, ids: []).response, for: key,
            policy: .negativeRecommendations, now: source.date.addingTimeInterval(-7 * 3_600), isNegative: true)
        let service = service(source, request: request, cache: cache)
        defer { withExtendedLifetime(service) {} }
        let recorder = MovieDiscoveryEventRecorder()
        let stream = await service.events(request: request, kinds: [.trending, .popular])
        let consumer = Task { await recorder.consume(stream) }
        defer { consumer.cancel() }
        try await dataSafetyEventually("A stale negative entry must be delivered and revalidated alongside a missing entry.") {
            source.calls.count == 2 && recorder.value(.popular)?.shelf.freshness == .stale
        }
        #expect(recorder.value(.popular)?.shelf.results.isEmpty == true)
        #expect(recorder.value(.trending) == nil)
        for index in source.calls.indices { source.resolve(index, result: .success(source.stored(source.calls[index].kind, ids: []))) }
        await consumer.value
        let read = await cache.read(MovieDiscoveryResponse.self, for: key, now: source.date)
        #expect(read?.entry.isNegative == true)
        #expect(read?.entry.expiresAt == source.date.addingTimeInterval(6 * 3_600))
        #expect(read?.payload == nil)
        #expect(recorder.value(.popular)?.shelf.freshness == .fresh)
    }

    @Test func personalizedSeedsAndFallbackStaySerialWithinOneOfTheTwoNetworkSlots() async throws {
        let source = MovieDiscoveryLoaderTestSource()
        defer { source.finishAll() }
        let watched = (1...5).map { id -> Movie in
            var movie = MovieSearchLifecycleTestSupport.movie(id: id)
            movie.watchedDate = source.date.addingTimeInterval(-Double(id))
            return movie
        }
        let request = source.request(watched: watched)
        let transport = request.transport(for: .personalizedRecommendations)
        var seedIDs: [Int] = []
        var fallbackIDs: [Int] = []
        var dependencies = dependencies(source, request: request)
        dependencies.fetchMovieRecommendations = { @MainActor id, _ in
            seedIDs.append(id)
            return try await self.network(source, kind: .personalizedRecommendations, transport: transport)
        }
        dependencies.fetchMovieSimilar = { @MainActor id, _ in
            fallbackIDs.append(id)
            return try await self.network(source, kind: .personalizedRecommendations, transport: transport)
        }
        let service = MovieDiscoveryService(dependencies: dependencies, cacheStore: nil)
        defer { withExtendedLifetime(service) {} }
        let recorder = MovieDiscoveryEventRecorder()
        let stream = await service.events(request: request, kinds: [.personalizedRecommendations, .trending, .popular])
        let task = Task { await recorder.consume(stream) }
        defer { task.cancel() }
        try await dataSafetyEventually("One seed and one independent row may start.") { source.calls.count == 2 }
        #expect(seedIDs.count == 1 && fallbackIDs.isEmpty)
        let firstSeed = try #require(source.calls.firstIndex { $0.kind == .personalizedRecommendations })
        source.resolve(firstSeed, result: .success(source.stored(.personalizedRecommendations, ids: [])))
        for expected in 3...4 {
            try await dataSafetyEventually("Only the next serial seed may start.") { source.calls.count == expected }
            #expect(source.active == 2 && fallbackIDs.isEmpty)
            source.resolve(expected - 1, result: .success(source.stored(.personalizedRecommendations, ids: [])))
        }
        try await dataSafetyEventually("The fallback must follow the three empty seed responses.") { source.calls.count == 5 }
        let expectedIDs = MovieDiscoverySeedBuilder.seedMovies(from: watched).prefix(3).compactMap(\.tmdbId)
        #expect(seedIDs == expectedIDs)
        #expect(transport.seedIDs == expectedIDs)
        #expect(fallbackIDs == [expectedIDs[0]])
        source.resolve(4, result: .success(source.stored(.personalizedRecommendations, ids: [80])))
        try await dataSafetyEventually("The completed personalized row must publish while trending still waits.") {
            recorder.value(.personalizedRecommendations)?.shelf.results.map(\.id) == [80] && source.calls.count == 6
        }
        let trending = try #require(source.calls.firstIndex { $0.kind == .trending })
        #expect(source.calls[trending].continuation != nil)
        #expect(source.calls[5].kind == .popular)
        source.resolve(trending, result: .success(source.stored(.trending)))
        source.resolve(5, result: .success(source.stored(.popular)))
        await task.value
        #expect(source.peak == 2 && seedIDs.count == 3 && fallbackIDs.count == 1)
        let value = try #require(recorder.value(.personalizedRecommendations))
        let similar = MovieDiscoveryOrigin(movieID: 80, seedID: expectedIDs[0], source: .similar, position: 1)
        #expect(value.shelf.origins == [similar])
        #expect(value.unfilteredResponse?.origins == [similar])
    }

    @Test(arguments: [false, true])
    func partialRefreshChecksPositiveFallbackAtFailureTime(expiresWhileWaiting: Bool) async throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("discovery-fallback-\(UUID())")
        defer { try? FileManager.default.removeItem(at: root) }
        let cache = TMDbMetadataCacheFileStore(baseDirectory: root)
        let source = MovieDiscoveryLoaderTestSource()
        defer { source.finishAll() }
        var first = MovieSearchLifecycleTestSupport.movie(id: 975)
        first.watchedDate = source.date
        let request = source.request(watched: [first, MovieSearchLifecycleTestSupport.movie(id: 976)])
        let kind = MovieDiscoveryShelfKind.personalizedRecommendations
        let key = MovieDiscoveryCacheKey.cacheKey(kind: kind, request: request)
        let cachedAt = source.date.addingTimeInterval(1 - TMDbMetadataCachePolicy.recommendations.staleDuration)
        let old = MovieDiscoveryResponse(kind: kind, results: [MovieSearchLifecycleTestSupport.result(id: 81)],
            generatedAt: cachedAt, seedIDs: [975, 976],
            origins: [MovieDiscoveryOrigin(movieID: 81, seedID: 975, source: .recommendations, position: 1)])
        await cache.write(old, for: key, policy: .recommendations, now: cachedAt)
        let service = service(source, request: request, cache: cache)
        defer { withExtendedLifetime(service) {} }
        let recorder = MovieDiscoveryEventRecorder()
        let stream = await service.events(request: request, kinds: [kind], forceRefresh: true)
        let task = Task { await recorder.consume(stream) }
        defer { task.cancel() }
        try await dataSafetyEventually("A usable complete row must arrive while the first seed waits.") {
            source.calls.count == 1 && recorder.value(kind)?.shelf.results.map(\.id) == [81]
        }
        source.resolve(0, result: .success(source.stored(kind, ids: [82])))
        try await dataSafetyEventually("The second seed must start after the first seed.") { source.calls.count == 2 }
        if expiresWhileWaiting { source.date = source.date.addingTimeInterval(2) }
        source.resolve(1, result: .failure(MovieDiscoveryShelfFailure(message: "Zweite Quelle fehlt")))
        try await dataSafetyEventually("No automatic retry or similar request after a partial refresh.") {
            recorder.finished
        }
        await task.value

        let last = try #require(recorder.events.last)
        if expiresWhileWaiting {
            guard case .partial(let value, let message) = last else {
                Issue.record("An expired positive response cannot replace a usable partial response.")
                return
            }
            #expect(!message.isEmpty)
            #expect(value.shelf.isPartial)
            #expect(value.shelf.freshness == nil)
            #expect(value.shelf.results.map(\.id) == [82])
            #expect(value.unfilteredResponse?.origins?.first?.movieID == 82)
        } else {
            guard case .failed(_, let message, let fallback) = last else {
                Issue.record("A still usable complete positive response must win over the partial response.")
                return
            }
            #expect(!message.isEmpty)
            #expect(fallback?.shelf.isPartial == false)
            #expect(fallback?.shelf.freshness == .stale)
            #expect(fallback?.shelf.results.map(\.id) == [81])
            #expect(fallback?.unfilteredResponse == old)
        }
        #expect(source.calls.count == 2 && source.peak == 1)
    }

    private func service(_ source: MovieDiscoveryLoaderTestSource, request: MovieDiscoveryRequest,
                         cache: TMDbMetadataCacheFileStore) -> MovieDiscoveryService {
        MovieDiscoveryService(dependencies: dependencies(source, request: request), cacheStore: cache)
    }

    private func dependencies(_ source: MovieDiscoveryLoaderTestSource,
                              request: MovieDiscoveryRequest) -> MovieDiscoveryService.Dependencies {
        let generic = request.transport(for: .trending)
        let regional = request.transport(for: .nowPlaying)
        let seeds = request.transport(for: .personalizedRecommendations)
        let providers = request.transport(for: .preferredProviders)
        return MovieDiscoveryService.Dependencies(
            fetchTrendingMovies: { _, _ in try await self.network(source, kind: .trending, transport: generic) },
            fetchNowPlayingMovies: { _, _ in try await self.network(source, kind: .nowPlaying, transport: regional) },
            fetchTopRatedMovies: { _ in try await self.network(source, kind: .topRated, transport: generic) },
            fetchPopularMovies: { _ in try await self.network(source, kind: .popular, transport: generic) },
            fetchMovieRecommendations: { _, _ in try await self.network(source, kind: .personalizedRecommendations, transport: seeds) },
            fetchMovieSimilar: { _, _ in try await self.network(source, kind: .personalizedRecommendations, transport: seeds) },
            fetchDiscoverMoviesWithWatchProviders: { _, _, _, _ in try await self.network(source, kind: .preferredProviders, transport: providers) },
            now: source.now)
    }

    private func network(_ source: MovieDiscoveryLoaderTestSource, kind: MovieDiscoveryShelfKind,
                         transport: MovieDiscoveryTransport) async throws -> TMDbSearchResponse {
        switch await source.fetch(kind, transport: transport) {
        case .success(let value):
            return TMDbSearchResponse(page: 1, results: value.response.results, total_pages: 1, total_results: value.response.results.count)
        case .failure(let error): throw error
        }
    }
}
