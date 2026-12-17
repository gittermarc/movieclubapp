import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieDiscoveryShelfLoaderTests {
    @Test func cachedAndCompletedRowsArriveWhileAnEarlierNetworkRowIsStillHeld() async throws {
        let source = MovieDiscoveryLoaderTestSource()
        defer { source.finishAll() }
        source.cache[.popular] = source.stored(.popular, ids: [90])
        source.cache[.nowPlaying] = source.stored(.nowPlaying, ids: [40], stale: true)
        let loader = MovieDiscoveryShelfLoader(source: source.source)
        let recorder = MovieDiscoveryEventRecorder()
        let stream = await loader.events(request: source.request(), kinds: [.trending, .topRated, .nowPlaying, .popular],
                                         forceRefresh: false, revalidateStale: true)
        let consumer = Task { await recorder.consume(stream) }
        defer { consumer.cancel() }
        try await dataSafetyEventually("All cache values must arrive while both network slots are held.") {
            source.calls.count == 2 && recorder.value(.popular) != nil && recorder.value(.nowPlaying) != nil
        }
        #expect(source.active == 2)
        #expect(recorder.value(.popular)?.shelf.results.map(\.id) == [90])
        #expect(recorder.value(.nowPlaying)?.shelf.freshness == .stale)
        #expect(!recorder.finished)
        let topRated = try #require(source.calls.firstIndex { $0.kind == .topRated })
        let trending = try #require(source.calls.firstIndex { $0.kind == .trending })
        source.resolve(topRated, result: .success(source.stored(.topRated, ids: [20])))
        try await dataSafetyEventually("A completed second row must be visible before the first finishes.") {
            recorder.value(.topRated)?.shelf.results.map(\.id) == [20] && source.calls.count == 3
        }
        #expect(source.calls[trending].continuation != nil)
        #expect(source.calls[2].kind == .nowPlaying)
        source.resolve(2, result: .failure(MovieDiscoveryShelfFailure(message: "Lokaler Teilfehler")))
        try await dataSafetyEventually("The failed row must retain its usable stale cache.") {
            recorder.events.contains { if case .failed(.nowPlaying, _, let fallback) = $0 { return fallback != nil }; return false }
        }
        #expect(!recorder.finished)
        source.resolve(trending, result: .success(source.stored(.trending, ids: [10])))
        await consumer.value
        #expect(source.peak == 2)
        #expect(recorder.value(.trending)?.shelf.results.map(\.id) == [10])
        #expect(recorder.value(.nowPlaying)?.shelf.results.map(\.id) == [40])
    }

    @Test func identicalFlightsAreSharedAndFilteredSeparatelyWithoutCancellingAnotherConsumer() async throws {
        let source = MovieDiscoveryLoaderTestSource()
        defer { source.finishAll() }
        let loader = MovieDiscoveryShelfLoader(source: source.source)
        let firstRequest = source.request()
        let secondRequest = source.request(watched: [MovieSearchLifecycleTestSupport.movie(id: 1)], limit: 1)
        let first = MovieDiscoveryEventRecorder()
        let second = MovieDiscoveryEventRecorder()
        let firstStream = await loader.events(request: firstRequest, kinds: [.popular], forceRefresh: true, revalidateStale: true)
        let secondStream = await loader.events(request: secondRequest, kinds: [.popular], forceRefresh: true, revalidateStale: true)
        let one = Task { await first.consume(firstStream) }
        let two = Task { await second.consume(secondStream) }
        defer { one.cancel(); two.cancel() }
        let key = MovieDiscoveryCacheKey.cacheKey(kind: .popular, request: firstRequest)
        try await movieDiscoveryEventually("Both consumers must join one active flight.") {
            guard !source.calls.isEmpty else { return false }
            return await loader.flights[key]?.consumers.count == 2
        }
        #expect(source.calls.count == 1)
        source.resolve(0, result: .success(source.stored(.popular, ids: [1, 2, 3])))
        await one.value
        await two.value
        #expect(first.value(.popular)?.shelf.results.map(\.id) == [1, 2, 3])
        #expect(second.value(.popular)?.shelf.results.map(\.id) == [2])

        let thirdStream = await loader.events(request: firstRequest, kinds: [.popular], forceRefresh: true, revalidateStale: true)
        let fourthStream = await loader.events(request: secondRequest, kinds: [.popular], forceRefresh: true, revalidateStale: true)
        let three = Task { await first.consume(thirdStream) }
        let four = Task { await second.consume(fourthStream) }
        defer { three.cancel(); four.cancel() }
        try await movieDiscoveryEventually("The refresh must also be shared.") {
            guard source.calls.count >= 2 else { return false }
            return await loader.flights[key]?.consumers.count == 2
        }
        three.cancel()
        await three.value
        try await movieDiscoveryEventually("Cancelling a consumer must detach only that consumer.") {
            await loader.flights[key]?.consumers.count == 1
        }
        #expect(source.calls.count == 2 && source.active == 1)
        source.resolve(1, result: .success(source.stored(.popular, ids: [1, 4])))
        await four.value
        #expect(second.value(.popular)?.shelf.results.map(\.id) == [4])
    }

    @Test func cancelledQueuedWorkIsRemovedAndRunningWorkKeepsItsSlotUntilActualCompletion() async throws {
        let source = MovieDiscoveryLoaderTestSource()
        defer { source.finishAll() }
        let loader = MovieDiscoveryShelfLoader(source: source.source)
        let held = await loader.events(request: source.request(), kinds: [.trending, .topRated],
                                       forceRefresh: true, revalidateStale: true)
        let heldTask = Task { for await _ in held {} }
        defer { heldTask.cancel() }
        try await dataSafetyEventually("Two independent rows must occupy the available slots.") { source.calls.count == 2 }
        let queued = await loader.events(request: source.request(), kinds: [.nowPlaying], forceRefresh: true, revalidateStale: true)
        let queuedTask = Task { for await _ in queued {} }
        try await movieDiscoveryEventually("The third row must be queued, not started.") { await loader.queue.count == 1 }
        queuedTask.cancel()
        heldTask.cancel()
        await queuedTask.value
        await heldTask.value
        try await movieDiscoveryEventually("Cancelled queued work must be removed.") { await loader.queue.isEmpty }
        let current = await loader.events(request: source.request(), kinds: [.popular], forceRefresh: true, revalidateStale: true)
        let currentTask = Task { for await _ in current {} }
        defer { currentTask.cancel() }
        try await movieDiscoveryEventually("New work must wait for actual transport completion.") { await loader.queue.count == 1 }
        #expect(source.calls.count == 2 && source.active == 2)
        source.resolve(0, result: .success(source.stored(source.calls[0].kind)))
        try await dataSafetyEventually("Only one new row may start after one held slot completes.") { source.calls.count == 3 }
        #expect(source.calls[2].kind == .popular)
        #expect(!source.calls.contains { $0.kind == .nowPlaying })
        #expect(source.peak == 2)
        source.resolve(1, result: .success(source.stored(source.calls[1].kind)))
        source.resolve(2, result: .success(source.stored(.popular)))
        await currentTask.value
    }

    @Test func aFallbackThatExpiresDuringTheFetchIsNotPublishedAsAUsableResult() async throws {
        let source = MovieDiscoveryLoaderTestSource()
        defer { source.finishAll() }
        source.cache[.popular] = source.stored(.popular, stale: true, usableUntil: source.date.addingTimeInterval(1))
        let loader = MovieDiscoveryShelfLoader(source: source.source)
        let recorder = MovieDiscoveryEventRecorder()
        let stream = await loader.events(request: source.request(), kinds: [.popular], forceRefresh: false, revalidateStale: true)
        let task = Task { await recorder.consume(stream) }
        defer { task.cancel() }
        try await dataSafetyEventually("Stale content must be visible before the held fetch fails.") {
            source.calls.count == 1 && recorder.value(.popular) != nil
        }
        source.date = source.date.addingTimeInterval(2)
        source.resolve(0, result: .failure(MovieDiscoveryShelfFailure(message: "Lokaler Fehler")))
        await task.value
        #expect(recorder.events.contains {
            if case .failed(.popular, _, nil) = $0 { return true }
            return false
        })
    }

    @Test func sharedSeedIDsKeepTitlesAndMembershipLocalAndAllCandidatesAvailable() async throws {
        let source = MovieDiscoveryLoaderTestSource()
        defer { source.finishAll() }
        let loader = MovieDiscoveryShelfLoader(source: source.source)
        let kind = MovieDiscoveryShelfKind.personalizedRecommendations
        let a = Movie(title: "Interner Nordtitel", year: "2024", tmdbId: 900)
        let b = Movie(title: "Interner Südtitel", year: "2024", tmdbId: 900)
        let north = source.request(watched: [a])
        let south = source.request(watched: [b], backlog: [MovieSearchLifecycleTestSupport.movie(id: 1)], limit: 1)
        let key = MovieDiscoveryCacheKey.cacheKey(kind: kind, request: north)
        #expect(MovieDiscoveryCacheKey.cacheKey(kind: kind, request: south) == key)
        let first = MovieDiscoveryEventRecorder()
        let second = MovieDiscoveryEventRecorder()
        let firstStream = await loader.events(request: north, kinds: [kind], forceRefresh: true, revalidateStale: true)
        let secondStream = await loader.events(request: south, kinds: [kind], forceRefresh: true, revalidateStale: true)
        let one = Task { await first.consume(firstStream) }
        let two = Task { await second.consume(secondStream) }
        defer { one.cancel(); two.cancel() }
        try await movieDiscoveryEventually("Both title variants must join the same public request.") {
            guard source.calls.count == 1 else { return false }
            return await loader.flights[key]?.consumers.count == 2
        }
        let sent = source.calls[0].transport
        #expect(sent.seedIDs == [900])
        #expect(sent.regionCode == nil && sent.preferredProviderIDs.isEmpty)
        let shared = source.recommendations(seed: 900, ids: Array(1...15))
        source.resolve(0, result: .success(shared))
        try await dataSafetyEventually("Both subscribers must finish after one public response.") {
            first.finished && second.finished
        }
        await one.value
        await two.value

        let northValue = try #require(first.value(kind))
        let southValue = try #require(second.value(kind))
        #expect(northValue.shelf.seedTitle == a.title)
        #expect(southValue.shelf.seedTitle == b.title)
        #expect(northValue.shelf.subtitle == kind.subtitle(regionCode: "DE", seedTitle: a.title))
        #expect(southValue.shelf.subtitle == kind.subtitle(regionCode: "DE", seedTitle: b.title))
        #expect(northValue.shelf.results.map(\.id) == Array(1...12))
        #expect(southValue.shelf.results.map(\.id) == [2])
        #expect(southValue.shelf.origins == [
            MovieDiscoveryOrigin(movieID: 2, seedID: 900, source: .recommendations, position: 2)
        ])
        #expect(northValue.unfilteredResponse == shared.response)
        #expect(southValue.unfilteredResponse == shared.response)
        #expect(source.calls.count == 1)
    }

    @Test func staleNegativeCannotHidePartialContentAndCancellationNeverReportsFallback() async throws {
        let source = MovieDiscoveryLoaderTestSource()
        defer { source.finishAll() }
        let loader = MovieDiscoveryShelfLoader(source: source.source)
        let kind = MovieDiscoveryShelfKind.personalizedRecommendations
        let request = source.request(watched: [
            Movie(title: "Start", year: "2024", watchedDate: source.date, tmdbId: 900),
            Movie(title: "Zweite Quelle", year: "2024", tmdbId: 901)
        ])
        source.cache[kind] = source.stored(kind, ids: [], stale: true)
        let recorder = MovieDiscoveryEventRecorder()
        let stream = await loader.events(request: request, kinds: [kind], forceRefresh: false, revalidateStale: true)
        let task = Task { await recorder.consume(stream) }
        defer { task.cancel() }
        try await dataSafetyEventually("The stale negative row must start a revalidation.") {
            source.calls.count == 1 && recorder.value(kind)?.shelf.results.isEmpty == true
        }
        let partial = source.recommendations(seed: 900, ids: [55], additionalSeed: 901, partial: true)
        source.resolve(0, result: .failure(MovieDiscoveryShelfFailure(message: "Quelle fehlt", partial: partial)))
        try await dataSafetyEventually("A partial response must end the current attempt.") { recorder.finished }
        await task.value
        let last = try #require(recorder.events.last)
        guard case .partial(let value, let message) = last else {
            Issue.record("A negative cache entry must not replace partial results.")
            return
        }
        #expect(message == "Quelle fehlt")
        #expect(value.shelf.freshness == nil && value.shelf.isPartial)
        #expect(value.shelf.results.map(\.id) == [55])
        #expect(value.unfilteredResponse == partial.response)

        source.cache[kind] = source.stored(kind, ids: [7], stale: true)
        let retry = MovieDiscoveryEventRecorder()
        let fresh = await loader.events(request: request, kinds: [kind], forceRefresh: true, revalidateStale: true)
        let retryTask = Task { await retry.consume(fresh) }
        defer { retryTask.cancel() }
        try await dataSafetyEventually("The retry must wait for an independent transport outcome.") {
            source.calls.count == 2 && retry.value(kind)?.shelf.results.map(\.id) == [7]
        }
        source.resolve(1, result: .failure(MovieDiscoveryShelfFailure(message: "Abbruch", isCancellation: true)))
        try await dataSafetyEventually("Cancellation must end the retry.") { retry.finished }
        await retryTask.value
        #expect(retry.events.last == .cancelled(kind))
        #expect(retry.events.count == 3)
        #expect(source.calls.count == 2)
    }

    @Test func evictedCompleteResponseStillProtectsOnlySubscribersWithVisibleCards() async throws {
        let source = MovieDiscoveryLoaderTestSource()
        defer { source.finishAll() }
        let kind = MovieDiscoveryShelfKind.personalizedRecommendations
        let loader = MovieDiscoveryShelfLoader(source: source.source)
        let complete = source.recommendations(seed: 900, ids: [7], additionalSeed: 901)
        source.cache[kind] = complete
        let a = Movie(title: "Im Norden", year: "2024", watchedDate: source.date, tmdbId: 900)
        let b = Movie(title: "Im Süden", year: "2024", watchedDate: source.date, tmdbId: 900)
        let extra = MovieSearchLifecycleTestSupport.movie(id: 901)
        let north = source.request(watched: [a, extra])
        let south = source.request(watched: [b, extra], backlog: [MovieSearchLifecycleTestSupport.movie(id: 7)])
        let key = MovieDiscoveryCacheKey.cacheKey(kind: kind, request: north)
        let first = MovieDiscoveryEventRecorder()
        let second = MovieDiscoveryEventRecorder()
        let firstStream = await loader.events(request: north, kinds: [kind], forceRefresh: true, revalidateStale: true)
        let secondStream = await loader.events(request: south, kinds: [kind], forceRefresh: true, revalidateStale: true)
        let one = Task { await first.consume(firstStream) }
        let two = Task { await second.consume(secondStream) }
        defer { one.cancel(); two.cancel() }
        try await movieDiscoveryEventually("Both projections must arrive before cache eviction.") {
            guard source.calls.count == 1, first.value(kind)?.shelf.results.map(\.id) == [7],
                  second.value(kind)?.shelf.results.isEmpty == true else { return false }
            return await loader.flights[key]?.consumers.count == 2
        }
        source.cache[kind] = nil
        let partial = source.recommendations(seed: 900, ids: [8], additionalSeed: 901, partial: true)
        source.resolve(0, result: .failure(MovieDiscoveryShelfFailure(message: "Quelle fehlt", partial: partial)))
        try await dataSafetyEventually("Both consumers must finish after one shared source failure.") {
            first.finished && second.finished
        }
        await one.value
        await two.value

        let firstEvent = try #require(first.events.last)
        let secondEvent = try #require(second.events.last)
        guard case .failed(_, _, let fallback) = firstEvent, case .partial(let temporary, _) = secondEvent else {
            Issue.record("A usable local fallback and a provisional result must coexist for the same flight.")
            return
        }
        #expect(fallback?.shelf.seedTitle == a.title)
        #expect(fallback?.shelf.results.map(\.id) == [7])
        #expect(fallback?.unfilteredResponse == complete.response)
        #expect(temporary.shelf.seedTitle == b.title)
        #expect(temporary.shelf.results.map(\.id) == [8])
        #expect(temporary.unfilteredResponse == partial.response)
        #expect(source.calls.count == 1)
    }
}
