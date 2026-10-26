import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieSelectionEnrichmentSessionTests {
    @Test func explicitStopBeforeTaskStartsDoesNotAcquireNetworkWork() async throws {
        let resources = DataSafetyResources(component: "selection-enrichment-stop-before-start")
        defer { try? resources.dispose() }
        let probe = SelectionEnrichmentSessionProbe()
        let session = makeSession(resources: resources, probe: probe)
        session.update(movies: [movie(1)], context: context())
        session.state.maximumRuntimeMinutes = 120
        await session.waitForPendingCacheReads()
        session.checkMissingMetadata()
        session.enrichment.cancelKeepingCompletedResults()
        await session.enrichment.waitForCurrentBatch()
        #expect(await probe.calls.isEmpty)
        #expect(!session.enrichment.isRunning)
        #expect(session.enrichment.wasCancelled)
        #expect(session.remainingMetadataCount == 1)
    }

    @Test func openingFilteringAndRenderingNeverLoadAndEachExplicitRoundStopsAtTwenty() async throws {
        let resources = DataSafetyResources(component: "selection-enrichment-explicit")
        defer { try? resources.dispose() }
        let probe = SelectionEnrichmentSessionProbe()
        let session = makeSession(resources: resources, probe: probe)
        let movies = (1...25).map { movie($0) }
        let original = movies
        let scope = context()
        session.update(movies: movies, context: scope)
        session.state.maximumRuntimeMinutes = 120
        await session.waitForPendingCacheReads()
        #expect(await probe.calls.isEmpty)
        #expect(session.unknownIDs.count == 25)

        session.checkMissingMetadata()
        await session.enrichment.waitForCurrentBatch()
        #expect(await probe.calls.count == 20)
        #expect(Set(await probe.calls) == Set(1...20))
        #expect(session.enrichment.total == 20)
        #expect(session.enrichment.completed == 20)
        #expect(!session.enrichment.isRunning)
        #expect(session.poolIDs.count == 20)
        #expect(session.unknownIDs.count == 5)
        session.update(movies: movies, context: scope)
        await session.waitForPendingCacheReads()
        #expect(await probe.calls.count == 20)
        #expect(session.remainingMetadataCount == 5)

        session.checkMissingMetadata()
        await session.enrichment.waitForCurrentBatch()
        #expect(await probe.calls.count == 25)
        #expect(session.enrichment.total == 5)
        #expect(session.remainingMetadataCount == 0)
        #expect(session.poolIDs.count == 25)
        #expect(movies == original)
        #expect(await probe.providerCalls == 0)
    }

    @Test func ineligibleDuplicateDoesNotConsumeTheSharedTMDbIDBeforeAnUnknownCandidate() async throws {
        let resources = DataSafetyResources(component: "selection-enrichment-duplicate-id")
        defer { try? resources.dispose() }
        let probe = SelectionEnrichmentSessionProbe()
        let session = makeSession(resources: resources, probe: probe)
        let alpha = Movie(id: UUID(), title: "Alpha", year: "2026", tmdbId: 42, genreIds: [35])
        let beta = Movie(id: UUID(), title: "Beta", year: "2026", tmdbId: 42)
        session.update(movies: [alpha, beta], context: context())
        session.state.genreIDs = [18]
        await session.waitForPendingCacheReads()
        #expect(session.evaluation(for: alpha.id).status == .notMatching)
        #expect(session.evaluation(for: beta.id).status == .unknown)
        #expect(session.metadataCandidateIDs == [42])

        session.checkMissingMetadata()
        await session.enrichment.waitForCurrentBatch()
        #expect(await probe.calls == [42])
        #expect(session.evaluation(for: alpha.id).status == .notMatching)
        #expect(session.evaluation(for: beta.id).status == .matching)
        #expect(session.poolIDs == [beta.id])
        #expect(alpha.genreIds == [35])
        #expect(beta.genreIds == nil)
        #expect(await probe.providerCalls == 0)
    }

    @Test func searchPrioritizesOnlyItsCurrentEligibleSourceAndCancelsOldProgress() async throws {
        let resources = DataSafetyResources(component: "selection-enrichment-search")
        defer { try? resources.dispose() }
        let probe = SelectionEnrichmentSessionProbe(held: true)
        let session = makeSession(resources: resources, probe: probe)
        let alpha = movie(1, title: "Alpha")
        let beta = movie(2, title: "Beta")
        let source = [beta, alpha]
        session.update(movies: source, context: context())
        session.state.maximumRuntimeMinutes = 120
        await session.waitForPendingCacheReads()
        session.setSearchText("Alpha")
        #expect(session.metadataCandidateIDs == [1])
        session.checkMissingMetadata()
        let sourceChange = Task { @MainActor in
            await probe.waitForCalls(1)
            session.setSearchText("Beta")
            #expect(!session.enrichment.isRunning)
            #expect(session.metadataCandidateIDs == [2])
            await probe.release()
        }
        // Capture the current batch on MainActor before the mutation task can
        // resume there. This waits for the old UI consumer's actual end.
        await session.enrichment.waitForCurrentBatch()
        await sourceChange.value
        #expect(session.factsByID[alpha.id]?.runtimeMinutes == nil)
        #expect(session.poolIDs.isEmpty)
        #expect(await probe.calls == [1])

        session.checkMissingMetadata()
        await session.enrichment.waitForCurrentBatch()
        #expect(session.factsByID[beta.id]?.runtimeMinutes == 110)
        #expect(session.factsByID[alpha.id]?.runtimeMinutes == nil)
        #expect(await probe.calls == [1, 2])
    }

    @Test func sourceAndFullActivationRoundTripsDoNotReviveAnOldBatch() async throws {
        let resources = DataSafetyResources(component: "selection-enrichment-activation")
        defer { try? resources.dispose() }
        let probe = SelectionEnrichmentSessionProbe(held: true)
        let session = makeSession(resources: resources, probe: probe)
        let originalMovie = movie(42)
        let a = context()
        session.update(movies: [originalMovie], context: a)
        session.state.maximumRuntimeMinutes = 120
        await session.waitForPendingCacheReads()
        session.checkMissingMetadata()
        let restored = MovieSelectionFilterContext(context: .init(groupId: a.context.groupId, activationID: UUID()),
            memberID: a.memberID, profileActivationID: UUID())
        let roundTrip = Task { @MainActor in
            await probe.waitForCalls(1)
            session.stop()
            session.update(movies: [movie(84)], context: context(group: "other"))
            session.stop()
            session.update(movies: [originalMovie], context: restored)
            session.state.maximumRuntimeMinutes = 120
            await session.waitForPendingCacheReads()
            await probe.release()
        }
        await session.enrichment.waitForCurrentBatch()
        await roundTrip.value
        #expect(session.factsByID[originalMovie.id]?.runtimeMinutes == nil)
        #expect(session.unknownIDs == [originalMovie.id])
        #expect(session.poolIDs.isEmpty)
        #expect(!session.enrichment.hasStarted)
        #expect(await probe.calls == [42])
    }

    @Test func partialSuccessRemainsUsableAndFailuresNeedOneBoundedExplicitRetry() async throws {
        let resources = DataSafetyResources(component: "selection-enrichment-partial")
        defer { try? resources.dispose() }
        let probe = SelectionEnrichmentSessionProbe(failingIDs: [2])
        let session = makeSession(resources: resources, probe: probe)
        let first = movie(1)
        let second = movie(2)
        session.update(movies: [first, second], context: context())
        session.state.maximumRuntimeMinutes = 120
        await session.waitForPendingCacheReads()
        session.checkMissingMetadata()
        await session.enrichment.waitForCurrentBatch()
        #expect(session.poolIDs == [first.id])
        #expect(session.unknownIDs == [second.id])
        #expect(session.enrichment.failureCount == 1)
        #expect(session.enrichment.results[2]?.failures.first?.kind == .offline)
        #expect(session.enrichment.retryableIDs == [2])
        #expect(await probe.calls.count == 2)

        session.checkMissingMetadata(retry: true)
        await session.enrichment.waitForCurrentBatch()
        #expect(await probe.calls.filter { $0 == 1 }.count == 1)
        #expect(await probe.calls.filter { $0 == 2 }.count == 2)
        #expect(session.enrichment.retryableIDs.isEmpty)
        session.checkMissingMetadata(retry: true)
        await session.enrichment.waitForCurrentBatch()
        #expect(await probe.calls.count == 3)
        #expect(session.poolIDs == [first.id])
        #expect(session.enrichment.failureCount == 1)
        #expect(await probe.providerCalls == 0)
    }

    @Test func explicitStopRetainsCompletedFilmsBeforeTheNextGroupedProgressPublication() async throws {
        let resources = DataSafetyResources(component: "selection-enrichment-stop-partial")
        defer { try? resources.dispose() }
        let probe = SelectionEnrichmentSessionProbe(held: true, immediateIDs: [1])
        let session = makeSession(resources: resources, probe: probe)
        let movies = (1...6).map { movie($0) }
        session.update(movies: movies, context: context())
        session.state.maximumRuntimeMinutes = 120
        await session.waitForPendingCacheReads()
        session.checkMissingMetadata()
        // A fourth transport is admitted only after the service has collected
        // film 1; the other three transports remain held. No group of three
        // completed films has been published yet.
        await probe.waitForCalls(4)
        #expect(session.enrichment.completed == 0)
        #expect(session.factsByID[movies[0].id]?.runtimeMinutes == nil)
        session.enrichment.cancelKeepingCompletedResults()
        #expect(session.enrichment.isCancelling)
        await session.enrichment.waitForCurrentBatch()
        #expect(session.enrichment.wasCancelled)
        #expect(!session.enrichment.isRunning)
        #expect(session.enrichment.completed == 1)
        #expect(session.enrichment.total == 6)
        #expect(session.factsByID[movies[0].id]?.runtimeMinutes == 110)
        #expect(session.poolIDs == [movies[0].id])
        #expect(session.enrichment.attemptedIDs == [1])
        #expect(session.remainingMetadataCount == 5)
        #expect(await probe.calls.count == 4)
        await probe.release()
        #expect(await probe.providerCalls == 0)
    }

    @Test func spinLockPreventsNewWorkAndInvalidatesAlreadyRunningPublication() async throws {
        let resources = DataSafetyResources(component: "selection-enrichment-spin-lock")
        defer { try? resources.dispose() }
        let probe = SelectionEnrichmentSessionProbe(held: true)
        let session = makeSession(resources: resources, probe: probe)
        let candidate = movie(7)
        session.update(movies: [candidate], context: context())
        session.state.maximumRuntimeMinutes = 120
        await session.waitForPendingCacheReads()
        session.setInteractionLocked(true)
        session.checkMissingMetadata()
        #expect(await probe.calls.isEmpty)
        #expect(!session.canCheckMetadata)
        session.setInteractionLocked(false)
        session.checkMissingMetadata()
        let lock = Task { @MainActor in
            await probe.waitForCalls(1)
            session.setInteractionLocked(true)
            await probe.release()
        }
        await session.enrichment.waitForCurrentBatch()
        await lock.value
        #expect(session.factsByID[candidate.id]?.runtimeMinutes == nil)
        #expect(session.poolIDs.isEmpty)
        #expect(!session.enrichment.isRunning)
        #expect(await probe.calls == [7])
    }

    private func makeSession(resources: DataSafetyResources,
                             probe: SelectionEnrichmentSessionProbe) -> MovieSelectionFilterSession {
        let service = MoviePlanningEnrichmentService(
            repository: TMDbMetadataRepository(cacheStore: TMDbMetadataCacheFileStore(baseDirectory: resources.rootURL)),
            transport: .init(facts: { try await probe.facts($0) }, providers: { _, _ in
                await probe.recordProvider()
                return nil
            }))
        let session = MovieSelectionFilterSession(reader: MovieSelectionCacheReader { _ in .init(status: .missing) })
        session.attachMetadata(.init(service: service, groups: nil))
        return session
    }

    private func movie(_ id: Int, title: String? = nil) -> Movie {
        Movie(id: UUID(uuidString: String(format: "11000000-0000-0000-0000-%012d", id))!,
              title: title ?? String(format: "Film %03d", id), year: "2026", tmdbId: id)
    }

    private func context(group: String = "club") -> MovieSelectionFilterContext {
        .init(context: .init(groupId: group, activationID: UUID()), memberID: UUID(), profileActivationID: UUID())
    }

}

private actor SelectionEnrichmentSessionProbe {
    private(set) var calls: [Int] = []
    private(set) var providerCalls = 0
    private var held: Bool
    private let failingIDs: Set<Int>
    private let immediateIDs: Set<Int>
    private var gates: [CheckedContinuation<Void, Never>] = []
    private var observers: [(Int, CheckedContinuation<Void, Never>)] = []

    init(held: Bool = false, failingIDs: Set<Int> = [], immediateIDs: Set<Int> = []) {
        self.held = held
        self.failingIDs = failingIDs
        self.immediateIDs = immediateIDs
    }

    func facts(_ id: Int) async throws -> MoviePlanningFacts {
        calls.append(id)
        let ready = observers.filter { calls.count >= $0.0 }
        observers.removeAll { calls.count >= $0.0 }
        ready.forEach { $0.1.resume() }
        if held && !immediateIDs.contains(id) { await withCheckedContinuation { gates.append($0) } }
        if failingIDs.contains(id) { throw URLError(.notConnectedToInternet) }
        return .init(movieID: id, genreIDs: [18], runtimeMinutes: 110)
    }

    func recordProvider() { providerCalls += 1 }
    func waitForCalls(_ count: Int) async {
        if calls.count >= count { return }
        await withCheckedContinuation { observers.append((count, $0)) }
    }
    func release() {
        held = false
        let pending = gates
        gates = []
        pending.forEach { $0.resume() }
    }
}
