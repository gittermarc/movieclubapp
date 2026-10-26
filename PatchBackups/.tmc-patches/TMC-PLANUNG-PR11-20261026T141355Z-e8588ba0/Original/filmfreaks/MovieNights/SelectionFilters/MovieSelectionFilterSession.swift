import Combine
import Foundation

/// Local window/presentation state. It owns small facts, not a second MovieStore.
@MainActor
final class MovieSelectionFilterSession: ObservableObject {
    @Published var state = MovieSelectionFilterState() {
        didSet {
            if oldValue != state, !isUpdating {
                publishPoolIfChanged()
                startCacheReadIfNeeded()
            }
        }
    }
    @Published private(set) var factsByID: [UUID: MovieSelectionCandidateFacts] = [:]
    @Published private(set) var isLoading = false
    @Published private(set) var revision = UUID()
    @Published private(set) var activationRevision = UUID()
    let poolChanges = PassthroughSubject<Set<UUID>, Never>()

    private let reader: MovieSelectionCacheReader
    private var context: MovieSelectionFilterContext?
    private var seeds: [UUID: MovieSelectionFactSeed] = [:]
    private var candidateIDs: Set<UUID> = []
    private var cachedDetails: [Int: MovieSelectionCachedDetails] = [:]
    private var generation = UUID()
    private var task: Task<Void, Never>?
    private var lastPool: Set<UUID> = []
    private var isUpdating = false

    init(reader: MovieSelectionCacheReader = .live()) { self.reader = reader }

    var poolIDs: Set<UUID> {
        Set(candidateIDs.filter { includes($0) })
    }
    var unknownIDs: Set<UUID> {
        Set(candidateIDs.filter { status(for: $0) == .unknown })
    }

    func evaluation(for id: UUID) -> MovieSelectionFilterEvaluation {
        guard let facts = factsByID[id] else {
            return .init(status: state.isActive ? .unknown : .matching,
                         reasons: state.isActive ? ["Für diesen Film sind keine lokalen Prüfdaten verfügbar."] : [],
                         freshnessDescription: nil)
        }
        return MovieSelectionFilterEngine.evaluate(facts: facts, state: state)
    }

    func includes(_ id: UUID) -> Bool {
        let status = status(for: id)
        return status == .matching || (state.includeUnknown && status == .unknown)
    }

    private func status(for id: UUID) -> MovieSelectionFilterStatus {
        guard let facts = factsByID[id] else { return state.isActive ? .unknown : .matching }
        return MovieSelectionFilterEngine.status(facts: facts, state: state)
    }

    func update(movies: [Movie], context newContext: MovieSelectionFilterContext,
                candidateIDs requestedIDs: Set<UUID>? = nil) {
        var next: [UUID: MovieSelectionFactSeed] = [:]
        for movie in movies where next[movie.id] == nil { next[movie.id] = MovieSelectionFactSeed(movie: movie) }
        let nextIDs = requestedIDs ?? Set(next.keys)
        guard context != newContext || seeds != next || candidateIDs != nextIDs else { return }
        let changedContext = context != nil && context != newContext
        isUpdating = true
        task?.cancel()
        task = nil
        generation = UUID()
        if changedContext {
            activationRevision = UUID()
            state = MovieSelectionFilterState()
        }
        context = newContext
        seeds = next
        candidateIDs = nextIDs
        rebuildFacts()
        isLoading = false
        isUpdating = false
        startCacheReadIfNeeded()
    }

    private func startCacheReadIfNeeded() {
        guard !isUpdating, task == nil, state.isActive, let newContext = context else { return }
        let ids = Array(Set(seeds.values.compactMap { seed -> Int? in
            guard let id = seed.tmdbID, cachedDetails[id] == nil else { return nil }
            if state.maximumRuntimeMinutes != nil { return id }
            if !state.genreIDs.isEmpty, factsByID[seed.movieID]?.genresComplete != true { return id }
            return nil
        })).sorted()
        guard !ids.isEmpty else { return }
        let request = generation
        isLoading = true
        let reader = reader
        task = Task { [weak self] in
            for start in stride(from: 0, to: ids.count, by: 32) {
                guard !Task.isCancelled else { return }
                let block = Array(ids[start..<min(start + 32, ids.count)])
                let values = await reader.readBatch(block)
                guard let self, !Task.isCancelled, self.generation == request, self.context == newContext else { return }
                self.cachedDetails.merge(values) { _, new in new }
                self.rebuildFacts()
                await Task.yield()
            }
            guard let self, !Task.isCancelled, self.generation == request, self.context == newContext else { return }
            self.isLoading = false
            self.task = nil
            self.startCacheReadIfNeeded()
        }
    }

    /// Call synchronously on real group/profile activation, including A→B→A.
    /// Ordinary search/layout and navigation within the same choice do not stop.
    func stop() {
        isUpdating = true
        task?.cancel()
        task = nil
        generation = UUID()
        activationRevision = UUID()
        context = nil
        seeds = [:]
        candidateIDs = []
        factsByID = [:]
        isLoading = false
        state = MovieSelectionFilterState()
        isUpdating = false
        publishPoolIfChanged()
    }

    /// Await only this presentation's current cache work, without starting IO.
    func waitForPendingCacheReads() async {
        while let pending = task { await pending.value }
    }

    private func rebuildFacts() {
        factsByID = seeds.mapValues { seed in
            MovieSelectionCandidateFacts(seed: seed, cached: seed.tmdbID.flatMap { cachedDetails[$0] })
        }
        publishPoolIfChanged()
    }

    private func publishPoolIfChanged() {
        let pool = poolIDs
        guard pool != lastPool else { return }
        lastPool = pool
        revision = UUID()
        poolChanges.send(pool)
    }
}
