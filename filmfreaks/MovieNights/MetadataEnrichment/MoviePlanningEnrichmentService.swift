import Foundation

/// Long-lived planning owner. Existing detail/quick-add coordinators keep
/// their lifetimes; only explicit planning batches use this shared service.
actor MoviePlanningEnrichmentService {
    nonisolated static let maximumBatchSize = 20
    nonisolated static let maximumExplicitRetries = 1
    nonisolated static let processShared = MoviePlanningEnrichmentService(
        repository: TMDbMetadataRepository(cacheStore: TMDbMetadataCacheFileStore()),
        catalogRepository: WatchProviderCatalogRepository(),
        allowsRequests: { DataSafetyRuntime.allowsLiveServices }
    )

    nonisolated struct Transport: Sendable {
        let facts: @Sendable (Int) async throws -> MoviePlanningFacts
        let providers: @Sendable (Int, String) async throws -> TMDbWatchProvidersCountry?

        nonisolated static var live: Self {
            .init(facts: { try await TMDbAPI.shared.fetchMoviePlanningFacts(id: $0) },
                  providers: { try await TMDbAPI.shared.fetchMoviePlanningProviders(id: $0, region: $1) })
        }
    }

    private let repository: TMDbMetadataRepository
    private let catalogRepository: WatchProviderCatalogRepository?
    private let transport: Transport
    private let broker: MoviePlanningRequestBroker
    private let now: @Sendable () -> Date
    private let allowsRequests: @Sendable () -> Bool
    private var batches: [UUID: UUID] = [:]
    private var admissionOrder: UInt64 = 0
    private var outstandingRuns: [UUID: Int] = [:]
    private var latestOrders: [UUID: UInt64] = [:]

    init(repository: TMDbMetadataRepository,
         catalogRepository: WatchProviderCatalogRepository? = nil,
         transport: Transport = .live,
         broker: MoviePlanningRequestBroker = MoviePlanningRequestBroker(),
         now: @escaping @Sendable () -> Date = { Date() },
         allowsRequests: @escaping @Sendable () -> Bool = { true }) {
        self.repository = repository
        self.catalogRepository = catalogRepository
        self.transport = transport
        self.broker = broker
        self.now = now
        self.allowsRequests = allowsRequests
    }

    func runBatch(movieIDs: [Int], needs: MoviePlanningMetadataNeeds = .init(),
                  consumerID: UUID, attempt: Int = 0,
                  progress: @escaping @Sendable (MoviePlanningBatchProgress) async -> Void = { _ in }) async -> MoviePlanningBatchResult {
        let token = UUID()
        // Install admission synchronously before the first suspension. A
        // slower previous run may never overwrite a newer consumer token.
        admissionOrder &+= 1
        let order = admissionOrder
        outstandingRuns[consumerID, default: 0] += 1
        latestOrders[consumerID] = order
        batches[consumerID] = token
        await broker.activate(consumerID: consumerID, generation: token, order: order)
        var seen: Set<Int> = []
        var ids: [Int] = []
        for id in movieIDs where id > 0 && seen.insert(id).inserted {
            ids.append(id)
            if ids.count == Self.maximumBatchSize { break }
        }
        guard allowsRequests() else {
            await finishRun(consumerID: consumerID, token: token)
            let failure = MoviePlanningEnrichmentFailure(kind: .unavailable, retryAfter: nil)
            let values = Dictionary(uniqueKeysWithValues: ids.map {
                ($0, MoviePlanningMovieResult(facts: nil, providers: nil, failures: [failure]))
            })
            return .init(movieIDs: ids, results: values, cancelled: false)
        }
        guard isActive(consumerID: consumerID, token: token), !Task.isCancelled else {
            await finishRun(consumerID: consumerID, token: token)
            return .init(movieIDs: ids, results: [:], cancelled: true)
        }
        guard (0...Self.maximumExplicitRetries).contains(attempt) else {
            await finishRun(consumerID: consumerID, token: token)
            let failure = MoviePlanningEnrichmentFailure(kind: .retryLimitReached, retryAfter: nil)
            let values = Dictionary(uniqueKeysWithValues: ids.map {
                ($0, MoviePlanningMovieResult(facts: nil, providers: nil, failures: [failure]))
            })
            return .init(movieIDs: ids, results: values, cancelled: false)
        }
        await progress(.init(total: ids.count, completed: 0, results: [:]))
        var results: [Int: MoviePlanningMovieResult] = [:]
        var next = 0
        await withTaskCancellationHandler {
            await withTaskGroup(of: (Int, MoviePlanningMovieResult).self) { group in
                for _ in 0..<min(3, ids.count) {
                    let id = ids[next]
                    next += 1
                    group.addTask { (id, await self.load(id: id, needs: needs, consumerID: consumerID, token: token)) }
                }
                while let (id, value) = await group.next() {
                    guard isActive(consumerID: consumerID, token: token), !Task.isCancelled else {
                        group.cancelAll()
                        break
                    }
                    results[id] = value
                    // Publish a completed-film group, never intermediate
                    // endpoint fields or individual transport bytes.
                    if results.count.isMultiple(of: 3) || results.count == ids.count {
                        await progress(.init(total: ids.count, completed: results.count, results: results))
                    }
                    guard isActive(consumerID: consumerID, token: token), !Task.isCancelled else {
                        group.cancelAll()
                        break
                    }
                    if next < ids.count {
                        let id = ids[next]
                        next += 1
                        group.addTask { (id, await self.load(id: id, needs: needs, consumerID: consumerID, token: token)) }
                    }
                }
            }
        } onCancel: {
            Task { await self.cancel(consumerID: consumerID, token: token) }
        }
        let cancelled = !isActive(consumerID: consumerID, token: token) || Task.isCancelled
        await finishRun(consumerID: consumerID, token: token)
        return .init(movieIDs: ids, results: results, cancelled: cancelled)
    }

    /// One region catalog shares the exact scheduler and consumer lifetime of
    /// film requests. Catalog rows never trigger their own transport requests.
    func providerCatalog(regionCode: String, consumerID: UUID) async throws -> [TMDbWatchProvider] {
        guard let region = MovieSelectionStreamingFilter(regionCode: regionCode).normalizedRegionCode,
              let catalogRepository, allowsRequests() else {
            throw MoviePlanningCacheError.unavailable
        }
        let token = UUID()
        admissionOrder &+= 1
        let order = admissionOrder
        outstandingRuns[consumerID, default: 0] += 1
        latestOrders[consumerID] = order
        batches[consumerID] = token
        await broker.activate(consumerID: consumerID, generation: token, order: order)
        do {
            guard isActive(consumerID: consumerID, token: token), !Task.isCancelled else {
                throw CancellationError()
            }
            let value = try await broker.request(key: .catalog(region), consumerID: consumerID, generation: token) {
                guard self.allowsRequests() else { throw CancellationError() }
                return .catalog(try await catalogRepository.providers(regionCode: region))
            }
            guard isActive(consumerID: consumerID, token: token), !Task.isCancelled,
                  case .catalog(let providers) = value else { throw CancellationError() }
            await finishRun(consumerID: consumerID, token: token)
            return providers
        } catch {
            await finishRun(consumerID: consumerID, token: token)
            throw error
        }
    }

    private func finishRun(consumerID: UUID, token: UUID) async {
        if batches[consumerID] == token { batches[consumerID] = nil }
        await broker.cancel(consumerID: consumerID, generation: token)
        let remaining = (outstandingRuns[consumerID] ?? 1) - 1
        if remaining > 0 {
            outstandingRuns[consumerID] = remaining
        } else {
            outstandingRuns[consumerID] = nil
            let order = latestOrders.removeValue(forKey: consumerID) ?? 0
            await broker.forget(consumerID: consumerID, throughOrder: order)
        }
    }

    func cancel(consumerID: UUID) async {
        guard let token = batches.removeValue(forKey: consumerID) else { return }
        await broker.cancel(consumerID: consumerID, generation: token)
    }

    private func cancel(consumerID: UUID, token: UUID) async {
        guard batches[consumerID] == token else { return }
        batches[consumerID] = nil
        await broker.cancel(consumerID: consumerID, generation: token)
    }

    private func isActive(consumerID: UUID, token: UUID) -> Bool {
        batches[consumerID] == token && allowsRequests()
    }

    private func load(id: Int, needs: MoviePlanningMetadataNeeds,
                      consumerID: UUID, token: UUID) async -> MoviePlanningMovieResult {
        var facts: MovieSelectionCachedDetails?
        var providers: MoviePlanningProvidersResult?
        var failures: [MoviePlanningEnrichmentFailure] = []
        let transport = transport
        let broker = broker
        guard isActive(consumerID: consumerID, token: token), !Task.isCancelled else {
            return .init(facts: nil, providers: nil, failures: [.init(kind: .cancelled, retryAfter: nil)])
        }
        if needs.facts && (needs.needsGenres || needs.needsRuntime) {
            do {
                facts = try await repository.planningFacts(for: id, now: now(),
                    needsGenres: needs.needsGenres, needsRuntime: needs.needsRuntime) { id in
                    guard await self.isActive(consumerID: consumerID, token: token) else { throw CancellationError() }
                    let value = try await broker.request(key: .facts(id), consumerID: consumerID, generation: token) {
                        .facts(try await transport.facts(id))
                    }
                    guard case .facts(let facts) = value else { throw MoviePlanningTransportError.invalidResponse }
                    return facts
                }
            } catch {
                failures.append(.classify(error, now: now()))
                if isActive(consumerID: consumerID, token: token), !Task.isCancelled {
                    let cached = await repository.cachedPlanningFacts(for: id, now: now())
                    if cached.status.isUsable { facts = cached }
                }
            }
        }
        guard isActive(consumerID: consumerID, token: token), !Task.isCancelled else {
            return .init(facts: facts, providers: nil, failures: failures)
        }
        if let region = needs.providerRegionCode {
            do {
                providers = try await repository.planningProviders(for: id, regionCode: region, now: now()) { id, region in
                    guard await self.isActive(consumerID: consumerID, token: token) else { throw CancellationError() }
                    let value = try await broker.request(key: .providers(id, region), consumerID: consumerID, generation: token) {
                        .providers(try await transport.providers(id, region))
                    }
                    guard case .providers(let country) = value else { throw MoviePlanningTransportError.invalidResponse }
                    return country
                }
            } catch {
                failures.append(.classify(error, now: now()))
                if isActive(consumerID: consumerID, token: token), !Task.isCancelled {
                    let cached = await repository.cachedPlanningProviders(for: id, regionCode: region, now: now())
                    if cached.status.isUsable { providers = cached }
                }
            }
        }
        return .init(facts: facts, providers: providers, failures: failures)
    }
}
