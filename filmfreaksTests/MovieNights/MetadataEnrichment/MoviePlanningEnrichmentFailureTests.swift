import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MoviePlanningEnrichmentFailureTests {
    @Test func partialSuccessRetainsFailuresAnd429WaitsForExplicitRetryWithNoAutomaticRetry() async throws {
        let resources = DataSafetyResources(component: "planning-enrichment-errors")
        defer { try? resources.dispose() }
        let fixedNow = Date(timeIntervalSince1970: 2_000_000_000)
        let clock = MoviePlanningTestClock(fixedNow)
        let probe = MoviePlanningFailureTransport()
        let broker = MoviePlanningRequestBroker(now: { clock.date() })
        let service = MoviePlanningEnrichmentService(
            repository: TMDbMetadataRepository(cacheStore: TMDbMetadataCacheFileStore(baseDirectory: resources.rootURL)),
            transport: .init(facts: { try await probe.facts($0) }, providers: { _, _ in
                await probe.unwantedProviderCall(); return nil
            }), broker: broker, now: { clock.date() })
        let first = await service.runBatch(movieIDs: [1, 2, 3, 4], consumerID: UUID())
        #expect(first.results[1]?.failures.first?.kind == .offline)
        #expect(first.results[2]?.failures.first?.kind == .missingAPIKey)
        #expect(first.results[3]?.failures.first?.kind == .rateLimited)
        #expect(first.results[3]?.failures.first?.retryAfter == fixedNow.addingTimeInterval(60))
        #expect(first.results[3]?.failures.first?.canRetry(at: fixedNow) == false)
        #expect(first.results[3]?.failures.first?.canRetry(at: fixedNow.addingTimeInterval(60)) == true)
        #expect(first.results[4]?.facts?.runtimeMinutes == 99)
        #expect(first.results[4]?.failures.isEmpty == true)
        #expect(await probe.calls == [1: 1, 2: 1, 3: 1, 4: 1])
        #expect(await probe.providerCalls == 0)
        let retry = await service.runBatch(movieIDs: [3], consumerID: UUID(), attempt: 1)
        #expect(retry.results[3]?.failures.first?.kind == .rateLimited)
        #expect(await probe.calls[3] == 1)
        clock.advance(61)
        let successfulRetry = await service.runBatch(movieIDs: [3], consumerID: UUID(), attempt: 1)
        #expect(successfulRetry.results[3]?.facts?.runtimeMinutes == 99)
        #expect(successfulRetry.results[3]?.failures.isEmpty == true)
        #expect(await probe.calls[3] == 2)
        let exhausted = await service.runBatch(movieIDs: [1, 2, 3, 4], consumerID: UUID(), attempt: 2)
        #expect(exhausted.results[1]?.failures.first?.kind == .retryLimitReached)
        #expect(await probe.calls == [1: 1, 2: 1, 3: 2, 4: 1])
        // A consciously started later batch reuses the successful narrow
        // cache without calling either details or providers.
        _ = await service.runBatch(movieIDs: [4], consumerID: UUID())
        #expect(await probe.calls[4] == 1)
    }

    @Test func revokedGenerationCannotEnqueueAfterCancelAndCannotRevokeANewerLease() async throws {
        let broker = MoviePlanningRequestBroker()
        let consumer = UUID()
        let old = UUID()
        let current = UUID()
        await broker.activate(consumerID: consumer, generation: old, order: 1)
        await broker.cancel(consumerID: consumer, generation: old)
        await broker.activate(consumerID: consumer, generation: current, order: 2)
        // Deliberately deliver the old admission after the newer one. Actor
        // mailbox FIFO ordering is not an authorization assumption.
        await broker.activate(consumerID: consumer, generation: old, order: 1)
        await broker.cancel(consumerID: consumer, generation: old)
        do {
            _ = try await broker.request(key: .facts(42), consumerID: consumer, generation: old) {
                Issue.record("A revoked consumer reached the transport")
                return .facts(.init(movieID: 42, genreIDs: [18], runtimeMinutes: 100))
            }
            Issue.record("A revoked generation was accepted")
        } catch {
            #expect(error is CancellationError)
        }
        let value = try await broker.request(key: .facts(42), consumerID: consumer, generation: current) {
            .facts(.init(movieID: 42, genreIDs: [18], runtimeMinutes: 100))
        }
        guard case .facts(let facts) = value else { Issue.record("Missing facts"); return }
        #expect(facts.movieID == 42)
    }

    @Test func malformedRequestedProviderRegionRemainsAnExplicitFailure() async throws {
        let resources = DataSafetyResources(component: "planning-invalid-provider-region")
        defer { try? resources.dispose() }
        let probe = MoviePlanningFailureTransport()
        let service = MoviePlanningEnrichmentService(
            repository: TMDbMetadataRepository(cacheStore: TMDbMetadataCacheFileStore(baseDirectory: resources.rootURL)),
            transport: .init(facts: { try await probe.facts($0) }, providers: { _, _ in
                await probe.unwantedProviderCall(); return nil
            }))
        let result = await service.runBatch(movieIDs: [4],
            needs: .init(facts: false, providerRegionCode: "invalid-region"), consumerID: UUID())
        #expect(result.results[4]?.providers == nil)
        #expect(result.results[4]?.failures.isEmpty == false)
        #expect(await probe.providerCalls == 0)
        #expect(await probe.calls.isEmpty == true)
    }

    @Test func rejectedRuntimeAdmissionPerformsNoCacheOrTransportWork() async throws {
        let resources = DataSafetyResources(component: "planning-rejected-runtime")
        defer { try? resources.dispose() }
        let probe = MoviePlanningFailureTransport()
        // No cache store: reaching the repository would produce a cache
        // failure. Admission must instead return the explicit unavailable
        // result, before any cache or endpoint can be touched.
        let service = MoviePlanningEnrichmentService(repository: TMDbMetadataRepository(),
            transport: .init(facts: { try await probe.facts($0) }, providers: { _, _ in
                await probe.unwantedProviderCall(); return nil
            }), allowsRequests: { false })
        let result = await service.runBatch(movieIDs: [4], consumerID: UUID())
        #expect(result.results[4]?.failures.first?.kind == .unavailable)
        #expect(!result.cancelled)
        #expect(await probe.calls.isEmpty == true)
        #expect(await probe.providerCalls == 0)
    }
}

private actor MoviePlanningFailureTransport {
    private(set) var calls: [Int: Int] = [:]
    private(set) var providerCalls = 0

    func unwantedProviderCall() { providerCalls += 1 }

    func facts(_ id: Int) throws -> MoviePlanningFacts {
        calls[id, default: 0] += 1
        switch id {
        case 1: throw URLError(.notConnectedToInternet)
        case 2: throw TMDbError.missingAPIKey
        case 3 where calls[id] == 1: throw MoviePlanningTransportError.rateLimited(retryAfter: 60)
        default: return .init(movieID: id, genreIDs: [18], runtimeMinutes: 99)
        }
    }
}

private nonisolated final class MoviePlanningTestClock: @unchecked Sendable {
    private let lock = NSLock()
    private var value: Date

    init(_ value: Date) { self.value = value }

    func date() -> Date {
        lock.lock()
        defer { lock.unlock() }
        return value
    }

    func advance(_ seconds: TimeInterval) {
        lock.lock()
        defer { lock.unlock() }
        value = value.addingTimeInterval(seconds)
    }
}
