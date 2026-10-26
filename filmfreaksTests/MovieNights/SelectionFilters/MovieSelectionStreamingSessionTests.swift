import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieSelectionStreamingSessionTests {
    private let now = Date(timeIntervalSince1970: 1_800_000_000)

    @Test func cachedOffersAreReadOnceWithoutStartingAnExplicitBatch() async throws {
        let resources = DataSafetyResources(component: "streaming-session-cache-only")
        defer { try? resources.dispose() }
        let probe = StreamingSessionProbe(country: country())
        let fresh = MoviePlanningProvidersResult.confirmed(country(), status: .fresh, cachedAt: now)
        let negative = MoviePlanningProvidersResult.confirmed(nil, status: .fresh, cachedAt: now)
        let stale = MoviePlanningProvidersResult.confirmed(country(), status: .stale,
            cachedAt: now.addingTimeInterval(-10 * 86_400))
        let cached = [1: fresh, 2: negative, 3: stale]
        let session = makeSession(resources: resources, probe: probe, providerReader: .init { id, region in
            await probe.recordCacheRead(id, region)
            return cached[id] ?? .init(country: nil, outcome: .unknown, status: .missing, cachedAt: nil)
        })
        let movies = [movie(1), movie(2), movie(3), Movie(title: "No ID", year: "2026")]
        let scope = context()
        session.update(movies: movies, context: scope)
        session.state.streaming = filter()
        await session.waitForPendingCacheReads()

        #expect(session.poolIDs == [movies[0].id])
        #expect(session.evaluation(for: movies[1].id).status == .notMatching)
        #expect(session.unknownIDs == [movies[2].id, movies[3].id])
        #expect(session.metadataCandidateIDs == [3])
        #expect(await probe.providerCalls.isEmpty)
        #expect(await probe.detailCalls == 0)
        #expect(await probe.cacheReads.count == 3)

        session.setSearchText("Film")
        session.update(movies: movies, context: scope)
        session.refreshDecision()
        await session.waitForPendingCacheReads()
        #expect(await probe.cacheReads.count == 3)
        #expect(await probe.providerCalls.isEmpty)
        #expect(movies[0].watchedDate == nil)
    }

    @Test func explicitProviderBatchUsesTwentyIDsAndTheExactSelectedRegion() async throws {
        let resources = DataSafetyResources(component: "streaming-session-twenty")
        defer { try? resources.dispose() }
        let probe = StreamingSessionProbe(country: country())
        let session = makeSession(resources: resources, probe: probe)
        let movies = (1...25).map(movie)
        session.update(movies: movies, context: context())
        session.state.streaming = filter(region: "AT")
        await session.waitForPendingCacheReads()
        #expect(await probe.providerCalls.isEmpty)
        #expect(session.unknownIDs.count == 25)

        session.checkMissingMetadata()
        await session.enrichment.waitForCurrentBatch()
        let first = await probe.providerCalls
        #expect(first.count == 20)
        #expect(Set(first.map(\.movieID)) == Set(1...20))
        #expect(first.allSatisfy { $0.region == "AT" })
        #expect(await probe.detailCalls == 0)
        #expect(session.poolIDs.count == 20)
        #expect(session.unknownIDs.count == 5)
        #expect(session.remainingMetadataCount == 5)
        #expect(!session.enrichment.isRunning)
        #expect(movies.allSatisfy { $0.watchedDate == nil })

        session.checkMissingMetadata()
        await session.enrichment.waitForCurrentBatch()
        #expect(await probe.providerCalls.count == 25)
        #expect(session.poolIDs.count == 25)
        #expect(session.remainingMetadataCount == 0)
    }

    @Test func invalidActivatedStreamingSelectionCannotIncludeEveryUnknownMovie() async throws {
        let resources = DataSafetyResources(component: "streaming-session-invalid")
        defer { try? resources.dispose() }
        let probe = StreamingSessionProbe(country: country())
        let session = makeSession(resources: resources, probe: probe)
        session.update(movies: [movie(1)], context: context())
        session.state.includeUnknown = true
        session.state.streaming = .init(enabled: true, regionCode: "DE", providerIDs: [])
        await session.waitForPendingCacheReads()
        session.checkMissingMetadata()
        #expect(session.state.validationMessage != nil)
        #expect(session.poolIDs.isEmpty)
        #expect(!session.canCheckMetadata)
        #expect(await probe.providerCalls.isEmpty)

        session.state.streaming = .init(enabled: true, regionCode: "DE", providerIDs: [8], offerTypes: [])
        #expect(session.poolIDs.isEmpty)
        #expect(session.state.validationMessage != nil)
        session.state.streaming = .init(enabled: true, regionCode: "ZZ", providerIDs: [8])
        #expect(session.poolIDs.isEmpty)
        #expect(session.metadataCandidateIDs.isEmpty)
        session.state.streaming.enabled = false
        #expect(session.poolIDs.count == 1)
    }

    @Test func expiryRevokesTheDecisionEvenWhenUnknownInclusionKeepsTheSamePool() async throws {
        let resources = DataSafetyResources(component: "streaming-session-expiry")
        defer { try? resources.dispose() }
        let probe = StreamingSessionProbe(country: country())
        let clock = StreamingSessionClock(now)
        let cached = MoviePlanningProvidersResult.confirmed(country(), status: .fresh,
            cachedAt: now, expiresAt: now.addingTimeInterval(10))
        let session = makeSession(resources: resources, probe: probe,
            providerReader: .init { _, _ in cached }, now: { clock.date() })
        let candidate = movie(1)
        session.update(movies: [candidate], context: context())
        session.state.includeUnknown = true
        session.state.streaming = filter()
        await session.waitForPendingCacheReads()
        let revision = session.revision
        let activation = session.activationRevision
        #expect(session.evaluation(for: candidate.id).status == .matching)
        #expect(session.poolIDs == [candidate.id])

        clock.advance(11)
        #expect(!session.admitCandidate(candidate.id, expectedRevision: revision, expectedActivation: activation))
        #expect(session.revision != revision)
        #expect(session.decisionNotice != nil)
        #expect(session.evaluation(for: candidate.id).status == .unknown)
        #expect(session.poolIDs == [candidate.id])
        #expect(session.metadataCandidateIDs == [1])
        #expect(session.evaluation(for: candidate.id).reasons.contains { $0.contains("zuletzt bekannt") })
        #expect(session.admitCandidate(candidate.id, expectedRevision: session.revision, expectedActivation: activation))
        #expect(session.decisionNotice == nil)
        #expect(await probe.providerCalls.isEmpty)
    }

    @Test func aRestoredGroupCannotReviveAnOldRenderedRowActivation() async throws {
        let resources = DataSafetyResources(component: "streaming-session-row-activation-roundtrip")
        defer { try? resources.dispose() }
        let probe = StreamingSessionProbe(country: country())
        let session = makeSession(resources: resources, probe: probe)
        let candidate = movie(1)
        let original = context()
        session.update(movies: [candidate], context: original)
        let originalRevision = session.revision
        let originalActivation = session.activationRevision
        #expect(session.canUseSelection(activation: originalActivation))
        #expect(session.admitCandidate(candidate.id, expectedRevision: originalRevision,
            expectedActivation: originalActivation))

        let other = MovieSelectionFilterContext(context: .init(groupId: "other", activationID: UUID()),
            memberID: UUID(), profileActivationID: UUID())
        session.update(movies: [candidate], context: other)
        session.update(movies: [candidate], context: original)
        #expect(session.poolIDs == [candidate.id])
        #expect(!session.canUseSelection(activation: originalActivation))
        #expect(!session.admitCandidate(candidate.id, expectedActivation: originalActivation))
        #expect(!session.admitCandidate(candidate.id, expectedRevision: originalRevision,
            expectedActivation: originalActivation))
        #expect(session.canUseSelection(activation: session.activationRevision))
        #expect(session.admitCandidate(candidate.id, expectedRevision: session.revision,
            expectedActivation: session.activationRevision))
        #expect(await probe.providerCalls.isEmpty)
    }

    @Test func regionRoundTripNeverPublishesTheCanceledOriginalConsumer() async throws {
        let resources = DataSafetyResources(component: "streaming-session-region-roundtrip")
        defer { try? resources.dispose() }
        let held = MoviePlanningHeldTransport()
        let timestamp = now
        let service = MoviePlanningEnrichmentService(repository: TMDbMetadataRepository(
            cacheStore: TMDbMetadataCacheFileStore(baseDirectory: resources.rootURL)),
            transport: .init(facts: { await held.facts($0) }, providers: { await held.providers($0, $1) }),
            now: { timestamp })
        let session = MovieSelectionFilterSession(
            reader: .init { _ in .init(status: .missing) },
            providerReader: .init { _, _ in .init(country: nil, outcome: .unknown, status: .missing, cachedAt: nil) },
            now: { timestamp })
        session.attachMetadata(.init(service: service, groups: nil))
        let candidate = movie(42)
        session.update(movies: [candidate], context: context())
        session.state.streaming = filter()
        await session.waitForPendingCacheReads()
        let originalRevision = session.revision
        session.checkMissingMetadata()
        let change = Task { @MainActor in
            await held.waitForCalls(1)
            session.state.streaming.regionCode = "AT"
            session.state.streaming.regionCode = "DE"
            await session.waitForPendingCacheReads()
            await held.releaseAll()
        }
        await session.enrichment.waitForCurrentBatch()
        await change.value
        #expect(session.revision != originalRevision)
        #expect(session.providerFacts(for: candidate.id)?.result.outcome == .unknown)
        #expect(session.evaluation(for: candidate.id).status == .unknown)
        #expect(!session.enrichment.hasStarted)
        #expect(await held.calls == [.providers(42, "DE")])

        session.checkMissingMetadata()
        await session.enrichment.waitForCurrentBatch()
        #expect(session.providerFacts(for: candidate.id)?.result.outcome == .noOffers)
        #expect(session.evaluation(for: candidate.id).status == .notMatching)
        #expect(await held.calls == [.providers(42, "DE"), .providers(42, "DE")])
    }

    @Test func copiedPersonalProvidersRemainALocalChoiceWithoutChangingPreferences() async throws {
        let suite = try TestUserDefaultsSuite(prefix: "streaming-session-personal-copy")
        let preferences = WatchProviderPreferencesStore(defaults: suite.defaults)
        preferences.setPreferredProviderIDs([8, 9], regionCode: "DE")
        preferences.setPreferredProviderIDs([10], regionCode: "AT")
        let session = MovieSelectionFilterSession(reader: .init { _ in .init(status: .missing) },
            providerReader: .init { _, _ in .init(country: nil, outcome: .unknown, status: .missing, cachedAt: nil) })
        session.state.streaming = .init(enabled: true, regionCode: "DE")
        #expect(session.state.streaming.providerIDs.isEmpty)
        session.state.streaming.providerIDs = preferences.preferredProviderIDs(regionCode: "DE")
        #expect(session.state.streaming.providerIDs == [8, 9])
        session.state.streaming.providerIDs = [99]
        session.state.streaming.regionCode = "AT"
        #expect(preferences.preferredProviderIDs(regionCode: "DE") == [8, 9])
        #expect(preferences.preferredProviderIDs(regionCode: "AT") == [10])
    }

    private func makeSession(resources: DataSafetyResources, probe: StreamingSessionProbe,
                             providerReader: MovieSelectionProviderCacheReader = .init { _, _ in
                                 .init(country: nil, outcome: .unknown, status: .missing, cachedAt: nil)
                             }, now currentTime: (@Sendable () -> Date)? = nil) -> MovieSelectionFilterSession {
        let timestamp = now
        let service = MoviePlanningEnrichmentService(repository: TMDbMetadataRepository(
            cacheStore: TMDbMetadataCacheFileStore(baseDirectory: resources.rootURL)),
            transport: .init(facts: { id in await probe.facts(id) }, providers: { id, region in
                await probe.providers(id, region)
            }), now: { timestamp })
        let session = MovieSelectionFilterSession(reader: .init { _ in .init(status: .missing) },
            providerReader: providerReader, now: currentTime ?? { timestamp })
        session.attachMetadata(.init(service: service, groups: nil))
        return session
    }

    private func movie(_ id: Int) -> Movie {
        Movie(id: UUID(uuidString: String(format: "12000000-0000-0000-0000-%012d", id))!,
            title: String(format: "Film %03d", id), year: "2026", tmdbId: id)
    }

    private func context() -> MovieSelectionFilterContext {
        .init(context: .init(groupId: "club", activationID: UUID()), memberID: UUID(), profileActivationID: UUID())
    }

    private func filter(region: String = "DE") -> MovieSelectionStreamingFilter {
        .init(enabled: true, regionCode: region, providerIDs: [8])
    }

    private func country() -> TMDbWatchProvidersCountry {
        .init(link: "https://www.themoviedb.org/movie/42/watch", flatrate: [
            .init(provider_id: 8, provider_name: "Provider 8", logo_path: nil, display_priority: nil)
        ], ads: nil, free: nil, rent: nil, buy: nil)
    }
}

private actor StreamingSessionProbe {
    struct Call: Equatable, Sendable { let movieID: Int; let region: String }
    private let country: TMDbWatchProvidersCountry
    private(set) var providerCalls: [Call] = []
    private(set) var cacheReads: [Call] = []
    private(set) var detailCalls = 0

    init(country: TMDbWatchProvidersCountry) { self.country = country }
    func recordCacheRead(_ id: Int, _ region: String) { cacheReads.append(.init(movieID: id, region: region)) }
    func providers(_ id: Int, _ region: String) -> TMDbWatchProvidersCountry {
        providerCalls.append(.init(movieID: id, region: region))
        return country
    }
    func facts(_ id: Int) -> MoviePlanningFacts {
        detailCalls += 1
        return .init(movieID: id, genreIDs: [18], runtimeMinutes: 110)
    }
}

private nonisolated final class StreamingSessionClock: @unchecked Sendable {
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
