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
            await loader.flights[key]?.consumers.count == 2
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
            await loader.flights[key]?.consumers.count == 2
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
}
