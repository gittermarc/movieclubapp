import Foundation
import Testing
@testable import filmfreaks

/// A held projection deliberately ignores cancellation and still returns its
/// actual PR03 result. The host must reject it when its authority has changed.
@MainActor
final class MovieSearchClubRaceProbe {
    var now = MovieDiscoveryOriginFixture.now
    var gates: [Int: SnapshotBuildTestGate] = [:]
    private(set) var memberships: [Set<UUID>] = []
    private(set) var returned: [Int: [Int]] = [:]

    func begin(_ input: MovieTasteInput?) async -> Int {
        let index = memberships.count
        memberships.append(input?.memberIDs ?? [])
        if let gate = gates[index] { await gate.wait() }
        return index
    }

    func finish(_ index: Int, result: MovieDiscoveryShelfValue) {
        returned[index] = result.shelf.results.map(\.id)
    }
}

@MainActor
final class MovieSearchClubRaceFixture {
    typealias Club = MovieTasteClubFixture
    typealias Origin = MovieDiscoveryOriginFixture
    let resources: MovieRatingIntegrationFixture
    let movies: MovieStore
    let users: UserStore
    let collection: MovieSearchCollection
    let source: MovieDiscoveryProgressTestSource
    let probe: MovieSearchClubRaceProbe
    let model: MovieSearchViewModel
    private var tasks: [Task<Void, Never>] = []
    private(set) var completed: Set<Int> = []

    init(allKinds: Bool = false) throws {
        let runtime = DataSafetyRuntime.currentSnapshot
        try #require(runtime.launchDecision.mode == .testing)
        try #require(runtime.requiresIsolation && !runtime.allowsLiveServices)
        let resources = try MovieRatingIntegrationFixture(groupId: Club.group)
        do {
            try resources.persistence.saveMoviesImmediately(Origin.request().existingWatched, groupId: Club.group)
        } catch {
            resources.cleanup()
            throw error
        }
        self.resources = resources
        resources.defaults.set("DE", forKey: WatchProvidersRegionSettings.storageKey)
        let movies = resources.makeStore(useCloud: false)
        self.movies = movies
        let users = UserStore(useCloud: false, persistence: resources.persistence, defaults: resources.defaults,
            automaticallyLoadInitialCloudData: false, contextProvider: { movies.ratingWriteContext })
        self.users = users
        users.activate(context: movies.ratingWriteContext)
        users.users = [Club.strict]
        collection = MovieSearchCollection(store: movies, userStore: users)
        let source = MovieDiscoveryProgressTestSource(kinds: allKinds ? MovieDiscoveryShelfKind.allCases : [Origin.kind])
        self.source = source
        let probe = MovieSearchClubRaceProbe()
        self.probe = probe
        model = MovieSearchViewModel(existingWatched: [], dependencies: .init(
            searchMoviesPaged: { _, _ in MovieSearchLifecycleTestSupport.response(id: 50) },
            loadRecentQueries: { [] }, addRecentQuery: { _ in }, clearRecentQueries: {},
            discovery: source.client, now: { probe.now },
            rankClub: { value, request, input, hiddenIDs in
                let index = await probe.begin(input)
                let ranked = value.ranked(for: request, input: input, hiddenIDs: hiddenIDs)
                await probe.finish(index, result: ranked)
                return ranked
            }))
        model.bindDiscovery(to: collection, defaults: resources.defaults)
    }

    var clubRow: MovieDiscoveryShelfState? {
        model.discoveryRows.first { $0.kind == Origin.kind }
    }

    var cards: [Int] { clubRow?.shelf.results.map(\.id) ?? [] }

    func load(force: Bool = false) {
        let index = tasks.count
        tasks.append(Task { @MainActor [weak self, model] in
            await model.loadBoundDiscoveryIfNeeded(isSearchFieldFocused: false, force: force)
            self?.completed.insert(index)
        })
    }

    func cancelLoad() { tasks.last?.cancel() }
    func cancelFirstLoad() { tasks.first?.cancel() }

    func holdInitialResult(usableFor: TimeInterval = 120) async throws -> SnapshotBuildTestGate {
        let gate = SnapshotBuildTestGate()
        probe.gates[0] = gate
        load()
        try await dataSafetyEventually("Open the initial subscription.") { self.source.calls.count == 1 }
        try reply(0, usableFor: usableFor)
        try await dataSafetyEventually("Hold the local projection after receiving a complete pool.") { gate.isHolding }
        return gate
    }

    func reply(_ call: Int, usableFor: TimeInterval = 120, firstID: Int = 201) throws {
        let request = source.calls[call].request
        try #require(request.seedPlan.ids == [11, 12, 13])
        let response = try MovieRecommendationFixture.response([
            [Origin.hit(firstID, genres: [28])], [Origin.hit(202, genres: [18])]
        ])
        let deadline = probe.now.addingTimeInterval(usableFor)
        let stored = MovieDiscoveryStoredResponse(response: response, freshness: .fresh,
            freshUntil: deadline, usableUntil: deadline)
        source.send(.loaded(stored.value(for: request)), call: call, finish: true)
    }

    func cleanup() {
        model.suspend()
        for task in tasks { task.cancel() }
        for gate in probe.gates.values { gate.release() }
        source.finishAll()
        resources.cleanup()
    }
}
