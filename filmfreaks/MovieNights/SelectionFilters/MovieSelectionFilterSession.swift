import Combine
import Foundation

/// Local window/presentation state. It owns small facts, not a second MovieStore.
@MainActor
final class MovieSelectionFilterSession: ObservableObject {
    @Published var state = MovieSelectionFilterState() {
        didSet {
            if oldValue != state, !isUpdating {
                enrichment.invalidate()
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
    let enrichment: MovieSelectionEnrichmentModel

    private let reader: MovieSelectionCacheReader
    private var context: MovieSelectionFilterContext?
    private var seeds: [UUID: MovieSelectionFactSeed] = [:]
    private var candidateIDs: Set<UUID> = []
    private var cachedDetails: [Int: MovieSelectionCachedDetails] = [:]
    private var generation = UUID()
    private var task: Task<Void, Never>?
    private var lastPool: Set<UUID> = []
    private var isUpdating = false
    private var enrichmentObservation: AnyCancellable?
    private var activationObservations: [AnyCancellable] = []
    private var sourceMovies: [Movie] = []
    private var searchText = ""
    private var interactionLocked = false
    private var metadataExcludedIDs: Set<UUID> = []
    private weak var metadataGroups: CloudKitGroupStore?
    private var metadataScopeIsCurrent: @MainActor (MovieSelectionFilterContext) -> Bool = { _ in true }

    init(reader: MovieSelectionCacheReader = .live(),
         enrichment: MovieSelectionEnrichmentModel? = nil) {
        self.reader = reader
        self.enrichment = enrichment ?? MovieSelectionEnrichmentModel()
        enrichmentObservation = self.enrichment.objectWillChange.sink { [weak self] _ in self?.objectWillChange.send() }
    }

    func attachMetadata(_ environment: MovieSelectionMetadataEnvironment?) {
        enrichment.attach(environment?.service)
        metadataGroups = environment?.groups
    }

    func bindActivationSources(movies: MovieStore, users: UserStore,
                               metadata: MovieSelectionMetadataEnvironment?) {
        attachMetadata(metadata)
        metadataScopeIsCurrent = { [weak movies, weak users] original in
            guard let movies, let users, let memberID = original.memberID else { return false }
            return movies.ratingWriteContext == original.context
                && users.groupActivationID == original.profileActivationID
                && users.selectedUser?.id == original.memberID
                && users.users.contains { $0.id == memberID }
        }
        guard activationObservations.isEmpty else { return }
        activationObservations.append(movies.$currentGroupId.dropFirst().sink { [weak self] _ in self?.stop() })
        activationObservations.append(users.$selectedUser.map { $0?.id }.removeDuplicates().dropFirst()
            .sink { [weak self] _ in self?.stop() })
        activationObservations.append(users.$users.map { $0.map(\.id).sorted { $0.uuidString < $1.uuidString } }
            .removeDuplicates().dropFirst().sink { [weak self] _ in self?.stop() })
        if let groups = metadata?.groups {
            activationObservations.append(groups.$discovery.map(\.ticket).removeDuplicates().dropFirst()
                .sink { [weak self] _ in self?.enrichment.invalidate() })
        }
    }

    func setSearchText(_ value: String) {
        guard searchText != value else { return }
        searchText = value
        enrichment.invalidate()
    }

    func setInteractionLocked(_ value: Bool) {
        interactionLocked = value
        if value { enrichment.cancel() }
    }

    func setMetadataExcludedIDs(_ value: Set<UUID>) {
        guard metadataExcludedIDs != value else { return }
        metadataExcludedIDs = value
        enrichment.invalidate()
    }

    func invalidateMetadataScope() { enrichment.invalidate() }

    var metadataCandidateIDs: [Int] {
        guard state.isActive else { return [] }
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        var seen = Set<Int>()
        let sorted = sourceMovies.sorted {
            let order = $0.title.localizedCaseInsensitiveCompare($1.title)
            return order == .orderedSame ? $0.id.uuidString < $1.id.uuidString : order == .orderedAscending
        }
        return sorted.compactMap { movie in
            guard candidateIDs.contains(movie.id), !metadataExcludedIDs.contains(movie.id), let facts = factsByID[movie.id],
                  let id = facts.tmdbID,
                  query.isEmpty || movie.title.localizedCaseInsensitiveContains(query)
                    || movie.year.localizedCaseInsensitiveContains(query) else { return nil }
            let needsRuntime = state.maximumRuntimeMinutes != nil && facts.runtimeMinutes == nil
            let needsGenres = !state.genreIDs.isEmpty && !facts.genresComplete
            let staleNeeded = facts.cacheStatus == .stale && (state.maximumRuntimeMinutes != nil
                || (!state.genreIDs.isEmpty && facts.genresFromCache))
            if status(for: movie.id) == .notMatching && !staleNeeded { return nil }
            guard needsRuntime || needsGenres || staleNeeded else { return nil }
            guard seen.insert(id).inserted else { return nil }
            return id
        }
    }

    var remainingMetadataCount: Int {
        metadataCandidateIDs.filter { !enrichment.attemptedIDs.contains($0) }.count
    }

    var canCheckMetadata: Bool {
        context.map(metadataScopeIsCurrent) == true && !interactionLocked && !isLoading && !enrichment.isRunning
            && enrichment.isAvailable && remainingMetadataCount > 0
    }

    var canRetryMetadata: Bool {
        context.map(metadataScopeIsCurrent) == true && !interactionLocked && !isLoading
            && !enrichment.isRunning && enrichment.isAvailable && enrichment.hasRetryCandidates
    }

    func checkMissingMetadata(retry: Bool = false) {
        guard let originalContext = context, metadataScopeIsCurrent(originalContext), !interactionLocked, !isLoading,
              retry ? !enrichment.retryableIDs.isEmpty : canCheckMetadata else { return }
        let current = generation
        let ticket = metadataGroups?.discoveryTicket
        enrichment.start(movieIDs: retry ? enrichment.retryableIDs : metadataCandidateIDs,
            needs: .init(needsGenres: !state.genreIDs.isEmpty, needsRuntime: state.maximumRuntimeMinutes != nil),
            retry: retry) { [weak self] results in
                guard let self, self.generation == current, self.context == originalContext,
                      !self.interactionLocked, self.metadataScopeIsCurrent(originalContext),
                      self.metadataGroups?.discoveryTicket == ticket else { return }
                let values = results.compactMapValues(\.facts)
                self.cachedDetails.merge(values) { _, new in new }
                self.rebuildFacts()
            }
    }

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
        guard context != newContext || seeds != next || candidateIDs != nextIDs
            || sourceMovies != movies else { return }
        let changedContext = context != nil && context != newContext
        isUpdating = true
        enrichment.invalidate()
        task?.cancel()
        task = nil
        generation = UUID()
        if changedContext {
            activationRevision = UUID()
            state = MovieSelectionFilterState()
        }
        context = newContext
        seeds = next
        sourceMovies = movies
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
        enrichment.invalidate()
        task?.cancel()
        task = nil
        generation = UUID()
        activationRevision = UUID()
        context = nil
        seeds = [:]
        sourceMovies = []
        searchText = ""
        metadataExcludedIDs = []
        candidateIDs = []
        factsByID = [:]
        isLoading = false
        state = MovieSelectionFilterState()
        isUpdating = false
        publishPoolIfChanged()
    }

    /// Cancels finite network work without resetting choices when a sheet hides
    /// its source. No unbegun batch is allowed to survive a closed picker.
    func suspendMetadataWork() { enrichment.cancel() }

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
