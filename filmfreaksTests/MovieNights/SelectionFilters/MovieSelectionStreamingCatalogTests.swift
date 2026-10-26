import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieSelectionStreamingCatalogTests {
    @Test func catalogSharesTheThreeTransportBudgetAndDeduplicatesAcrossWindows() async throws {
        let resources = DataSafetyResources(component: "streaming-catalog-budget")
        defer { try? resources.dispose() }
        let probe = PlanningCatalogProbe()
        let (updates, continuation) = AsyncStream<(MoviePlanningRequestBroker.Key, Int)>.makeStream()
        let broker = MoviePlanningRequestBroker(onSubscription: { continuation.yield(($0, $1)) })
        let cache = TMDbMetadataCacheFileStore(baseDirectory: resources.rootURL)
        let catalog = WatchProviderCatalogRepository(dependencies: .init(fetchMovieWatchProviderCatalog: {
            await probe.catalog($0 ?? "invalid")
        }), cacheStore: cache)
        let service = MoviePlanningEnrichmentService(repository: TMDbMetadataRepository(cacheStore: cache),
            catalogRepository: catalog, transport: .init(facts: { await probe.facts($0) }, providers: { _, _ in nil }),
            broker: broker)
        let batch = Task { await service.runBatch(movieIDs: [1, 2, 3], consumerID: UUID()) }
        await probe.waitForCalls(3)
        let first = Task { try await service.providerCatalog(regionCode: "DE", consumerID: UUID()) }
        let second = Task { try await service.providerCatalog(regionCode: "de", consumerID: UUID()) }
        for await (key, count) in updates {
            if key == .catalog("DE"), count == 2 { break }
        }
        #expect(await probe.calls.count == 3)
        #expect(await broker.subscriberCount(for: .catalog("DE")) == 2)
        await probe.releaseAll()
        let result = await batch.value
        #expect(result.results.count == 3)
        #expect(try await first.value.map(\.provider_name) == ["DE"])
        #expect(try await second.value.map(\.provider_name) == ["DE"])
        #expect(await probe.calls.filter { $0 == "catalog.DE" }.count == 1)
        #expect(await probe.maximumActive <= 3)
        _ = try await service.providerCatalog(regionCode: "DE", consumerID: UUID())
        #expect(await probe.calls.filter { $0 == "catalog.DE" }.count == 1)
    }

    @Test func staleRegionConsumerCannotPublishAfterDEtoATtoDE() async throws {
        let resources = DataSafetyResources(component: "streaming-catalog-regions")
        defer { try? resources.dispose() }
        let probe = PlanningCatalogProbe()
        let service = MoviePlanningEnrichmentService(
            repository: TMDbMetadataRepository(cacheStore: TMDbMetadataCacheFileStore(baseDirectory: resources.rootURL)),
            catalogRepository: WatchProviderCatalogRepository(dependencies: .init(fetchMovieWatchProviderCatalog: {
                await probe.catalog($0 ?? "invalid")
            }), cacheStore: nil), transport: .init(facts: { await probe.facts($0) }, providers: { _, _ in nil }))
        let model = MovieSelectionCatalogModel()
        let old = Task { await model.load(regionCode: "DE", service: service, isCurrent: { true }) }
        await probe.waitForCalls(1)
        model.cancel()
        let middle = Task { await model.load(regionCode: "AT", service: service, isCurrent: { true }) }
        await probe.waitForCalls(2)
        model.cancel()
        let current = Task { await model.load(regionCode: "DE", service: service, isCurrent: { true }) }
        await probe.waitForCalls(3)
        await probe.releaseAll()
        await old.value
        await middle.value
        await current.value
        #expect(model.providers.map(\.provider_name) == ["DE"])
        #expect(model.didLoad)
        #expect(!model.isLoading)
        #expect(await probe.maximumActive <= 3)
    }

    @Test func expiredContextAndRuntimeBlockKeepCatalogUnknown() async throws {
        let resources = DataSafetyResources(component: "streaming-catalog-runtime")
        defer { try? resources.dispose() }
        let probe = PlanningCatalogProbe()
        let service = MoviePlanningEnrichmentService(
            repository: TMDbMetadataRepository(cacheStore: TMDbMetadataCacheFileStore(baseDirectory: resources.rootURL)),
            catalogRepository: WatchProviderCatalogRepository(dependencies: .init(fetchMovieWatchProviderCatalog: {
                await probe.catalog($0 ?? "invalid")
            }), cacheStore: nil), allowsRequests: { false })
        let model = MovieSelectionCatalogModel()
        await model.load(regionCode: "DE", service: service, isCurrent: { true })
        #expect(model.failure?.kind == .unavailable)
        #expect(!model.didLoad)
        #expect(model.providers.isEmpty)
        await model.load(regionCode: "DE", service: service, isCurrent: { false })
        #expect(await probe.calls.isEmpty)
        #expect(!model.isLoading)
    }

    @Test func importingPersonalChoicesCreatesOnlyALocalCopy() throws {
        let resources = DataSafetyResources(component: "streaming-personal-import")
        defer { try? resources.dispose() }
        resources.defaults.set("DE", forKey: WatchProvidersRegionSettings.storageKey)
        let preferences = WatchProviderPreferencesStore(defaults: resources.defaults)
        preferences.setPreferredProviderIDs([8, 119], regionCode: "DE")
        preferences.setPreferredProviderIDs([2], regionCode: "AT")
        let before = resources.defaults.dictionaryRepresentation() as NSDictionary
        let original = MovieSelectionStreamingFilter()
        let copied = MovieSelectionPersonalProviderImport.selection(current: original,
            defaults: resources.defaults, preferences: preferences)
        #expect(copied.enabled)
        #expect(copied.regionCode == "DE")
        #expect(copied.providerIDs == [8, 119])
        #expect(copied.offerTypes == [.flatrate, .free, .ads])
        #expect(!original.enabled)
        #expect(original.providerIDs.isEmpty)
        let austrian = MovieSelectionPersonalProviderImport.selection(
            current: .init(enabled: true, regionCode: "AT", providerIDs: [8]),
            defaults: resources.defaults, preferences: preferences)
        #expect(austrian.providerIDs == [2])
        #expect(resources.defaults.dictionaryRepresentation() as NSDictionary == before)
        #expect(resources.defaults.string(forKey: WatchProvidersRegionSettings.storageKey) == "DE")
    }
}

private actor PlanningCatalogProbe {
    private(set) var calls: [String] = []
    private(set) var maximumActive = 0
    private var active = 0
    private var released = false
    private var gates: [CheckedContinuation<Void, Never>] = []
    private var waiters: [(Int, CheckedContinuation<Void, Never>)] = []

    func facts(_ id: Int) async -> MoviePlanningFacts {
        await enter("facts.\(id)")
        return .init(movieID: id, genreIDs: [18], runtimeMinutes: 110)
    }
    func catalog(_ region: String) async -> [TMDbWatchProvider] {
        await enter("catalog.\(region)")
        return [.init(provider_id: 8, provider_name: region, logo_path: nil, display_priority: 0)]
    }
    func waitForCalls(_ count: Int) async {
        guard calls.count < count else { return }
        await withCheckedContinuation { waiters.append((count, $0)) }
    }
    func releaseAll() {
        released = true
        let pending = gates
        gates = []
        pending.forEach { $0.resume() }
    }
    private func enter(_ key: String) async {
        calls.append(key)
        active += 1
        maximumActive = max(active, maximumActive)
        let ready = waiters.filter { calls.count >= $0.0 }
        waiters.removeAll { calls.count >= $0.0 }
        ready.forEach { $0.1.resume() }
        if !released { await withCheckedContinuation { gates.append($0) } }
        active -= 1
    }
}
