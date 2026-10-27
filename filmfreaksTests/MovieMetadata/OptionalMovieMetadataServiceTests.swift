import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct OptionalMovieMetadataServiceTests {
    private typealias Service = OptionalMovieMetadataService

    @Test func manyFiniteMixedBatchesShareEndpointsAndThreeActualWorkers() async throws {
        let probe = OptionalMetadataTransportProbe()
        defer { probe.releaseAll() }
        let service = makeService(probe)
        let keys: [Service.Key] = (1...72).map {
            $0.isMultiple(of: 2) ? .details($0) : .credits($0)
        }
        let firstRequests = requests(keys)
        let secondRequests = requests(keys.reversed())
        let thirdRequests = requests(keys)
        var secondRegistered = false
        var thirdRegistered = false
        let first = Task { await service.results(for: firstRequests) }
        try await dataSafetyEventually("The first three metadata workers did not enter their local gates") {
            probe.running == 3
        }
        let second = Task {
            secondRegistered = true
            return await service.results(for: secondRequests)
        }
        let third = Task {
            thirdRegistered = true
            return await service.results(for: thirdRequests)
        }
        try await dataSafetyEventually("Parallel metadata batches did not register") {
            secondRegistered && thirdRegistered
        }
        #expect(probe.maximumRunning == 3)
        #expect(probe.calls.values.reduce(0, +) == 3)
        probe.releaseAll()
        let results = await (first.value, second.value, third.value)
        #expect(results.0.count == 72)
        #expect(results.1.count == 72)
        #expect(results.2.count == 72)
        #expect(probe.maximumRunning == 3)
        #expect(probe.running == 0)
        #expect(probe.calls.count == 72)
        #expect(probe.calls.values.allSatisfy { $0 == 1 })
    }

    @Test func failedReceiptWaitsFifteenMinutesAndNewSourceInvalidatesIt() async {
        let clock = OptionalMetadataTestClock()
        var calls = 0
        let service = Service(transport: .init(credits: { _ in
            calls += 1
            throw URLError(.notConnectedToInternet)
        }, details: { _ in
            Issue.record("The credits test must not request details")
            throw URLError(.badServerResponse)
        }), now: { clock.now })
        let request = Service.Request(key: .credits(42), sourceID: UUID())
        let original = await service.results(for: [request])
        #expect(original[request]?.payload == nil)
        #expect(original[request]?.retryAfter == clock.now.addingTimeInterval(900))
        clock.advance(899)
        let held = await service.results(for: [request])
        #expect(calls == 1)
        #expect(held[request]?.observedAt == original[request]?.observedAt)
        clock.advance(1)
        _ = await service.results(for: [request])
        #expect(calls == 2)
        let newSource = Service.Request(key: .credits(42), sourceID: UUID())
        _ = await service.results(for: [newSource])
        #expect(calls == 3)
    }

    @Test func successfulEmptyCreditsWaitTwentyFourHoursAndKeepObservationTime() async throws {
        let clock = OptionalMetadataTestClock()
        var calls = 0
        let service = Service(transport: .init(credits: { _ in
            calls += 1
            return TMDbCredits(cast: [], crew: [])
        }, details: { id in TMDbMovieDetails(id: id, title: "Local", vote_average: 0) }),
            now: { clock.now })
        let request = Service.Request(key: .credits(42), sourceID: UUID())
        let original = await service.results(for: [request])
        let first = try #require(original[request])
        guard case .credits(let credits)? = first.payload else {
            Issue.record("A successful empty credits response must retain its success payload")
            return
        }
        #expect(credits.cast.isEmpty)
        #expect(first.retryAfter == clock.now.addingTimeInterval(86_400))
        clock.advance(86_399)
        let held = await service.results(for: [request])
        #expect(calls == 1)
        #expect(held[request]?.observedAt == first.observedAt)
        clock.advance(1)
        let renewed = await service.results(for: [request])
        #expect(calls == 2)
        #expect(renewed[request]?.observedAt == clock.now)
        _ = await service.results(for: [.init(key: .credits(42), sourceID: UUID())])
        #expect(calls == 3)
    }

    @Test func invalidOldConsumerCannotPublishOrStartPendingRequestsButNewConsumerSharesFlight() async throws {
        let probe = OptionalMetadataTransportProbe()
        defer { probe.releaseAll() }
        let service = makeService(probe)
        var oldIsCurrent = true
        let oldRequests = requests((1...12).map { .credits($0) })
        let old = Task { await service.results(for: oldRequests, isCurrent: { oldIsCurrent }) }
        try await dataSafetyEventually("The old metadata run did not occupy its three local gates") {
            probe.running == 3
        }
        oldIsCurrent = false
        let currentRequests = requests([.credits(1), .details(99)])
        var currentRegistered = false
        let current = Task {
            currentRegistered = true
            return await service.results(for: currentRequests)
        }
        try await dataSafetyEventually("The new metadata consumer did not register") { currentRegistered }
        #expect(probe.running == 3)
        probe.releaseAll()
        let oldResult = await old.value
        let currentResult = await current.value
        #expect(oldResult.isEmpty)
        #expect(currentResult.count == 2)
        #expect(probe.calls[.credits(1)] == 1)
        #expect(probe.calls[.details(99)] == 1)
        #expect((4...12).allSatisfy { probe.calls[.credits($0)] == nil })
        #expect(probe.maximumRunning == 3)
    }

    @Test func rejectedAdmissionDoesNotInvokeEitherTransport() async {
        let probe = OptionalMetadataTransportProbe()
        let service = makeService(probe, allowsRequests: { false })
        let result = await service.results(for: requests([.credits(1), .details(2)]))
        #expect(result.isEmpty)
        #expect(probe.calls.isEmpty)
    }

    @Test func cancellingOneConsumerRetainsTransportNeededByAnotherConsumer() async throws {
        let probe = OptionalMetadataTransportProbe()
        defer { probe.releaseAll() }
        let service = makeService(probe)
        let first = Task { await service.results(for: requests((1...12).map { .credits($0) })) }
        try await dataSafetyEventually("Cancellation test workers did not reach their local gates") {
            probe.running == 3
        }
        let secondRequests = requests([.credits(1)])
        var secondRegistered = false
        let second = Task {
            secondRegistered = true
            return await service.results(for: secondRequests)
        }
        try await dataSafetyEventually("The retained consumer did not register") { secondRegistered }
        first.cancel()
        let cancelled = await first.value
        #expect(cancelled.isEmpty)
        #expect(probe.running == 3)
        probe.releaseAll()
        let retained = await second.value
        #expect(retained.count == 1)
        #expect(probe.calls[.credits(1)] == 1)
        #expect((4...12).allSatisfy { probe.calls[.credits($0)] == nil })
    }

    private func requests<S: Sequence>(_ keys: S) -> [Service.Request] where S.Element == Service.Key {
        keys.map { .init(key: $0, sourceID: UUID()) }
    }

    private func makeService(
        _ probe: OptionalMetadataTransportProbe,
        allowsRequests: @escaping @MainActor () -> Bool = { true }
    ) -> Service {
        Service(transport: .init(credits: { id in
            await probe.enter(.credits(id))
            return TMDbCredits(cast: [], crew: [])
        }, details: { id in
            await probe.enter(.details(id))
            return TMDbMovieDetails(id: id, title: "Local", vote_average: 0)
        }), allowsRequests: allowsRequests)
    }
}

@MainActor
private final class OptionalMetadataTransportProbe {
    private(set) var calls: [OptionalMovieMetadataService.Key: Int] = [:]
    private(set) var running = 0
    private(set) var maximumRunning = 0
    private var isReleased = false
    private var waiters: [CheckedContinuation<Void, Never>] = []

    func enter(_ key: OptionalMovieMetadataService.Key) async {
        calls[key, default: 0] += 1
        running += 1
        maximumRunning = max(maximumRunning, running)
        if !isReleased {
            await withCheckedContinuation { waiters.append($0) }
        }
        running -= 1
    }

    func releaseAll() {
        isReleased = true
        let held = waiters
        waiters.removeAll()
        for waiter in held { waiter.resume() }
    }
}

@MainActor
private final class OptionalMetadataTestClock {
    private(set) var now = Date(timeIntervalSince1970: 2_000_000_000)
    func advance(_ interval: TimeInterval) { now = now.addingTimeInterval(interval) }
}
