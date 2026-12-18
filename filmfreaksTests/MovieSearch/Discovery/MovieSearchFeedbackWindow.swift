import Foundation
import Testing
@testable import filmfreaks

/// A separate window with its own public subscriptions and projection jobs.
/// Only the real domain stores, feedback owner and isolated defaults are shared.
@MainActor
final class MovieSearchFeedbackWindow {
    static let kind = MovieDiscoveryShelfKind.personalizedRecommendations
    let collection: MovieSearchCollection
    let model: MovieSearchViewModel
    let source: MovieDiscoveryProgressTestSource
    let probe: MovieSearchClubRaceProbe
    private var tasks: [Task<Void, Never>] = []
    private var owners: [Int: Int] = [:]
    private var finished = Set<Int>()

    init(_ rig: MovieFeedbackTestRig, _ feedback: MovieFeedbackStore, popular: Bool = false) {
        let defaults = rig.resources.defaults
        defaults.set("DE", forKey: WatchProvidersRegionSettings.storageKey)
        collection = MovieSearchCollection(store: rig.movies, userStore: rig.users)
        let source = MovieDiscoveryProgressTestSource(kinds: popular ? [Self.kind, .popular] : [Self.kind])
        self.source = source
        let probe = MovieSearchClubRaceProbe()
        self.probe = probe
        model = MovieSearchViewModel(existingWatched: [], dependencies: .init(
            searchMoviesPaged: { _, _ in MovieSearchLifecycleTestSupport.response(id: 201) },
            loadRecentQueries: { [] }, addRecentQuery: { _ in }, clearRecentQueries: {},
            discovery: source.client, now: { probe.now },
            rankClub: { value, request, input, hiddenIDs in
                let index = await probe.begin(input)
                let ranked = value.ranked(for: request, input: input, hiddenIDs: hiddenIDs)
                await probe.finish(index, result: ranked)
                return ranked
            }))
        model.bindDiscovery(to: collection, defaults: defaults, feedback: feedback)
    }

    var row: MovieDiscoveryShelfState? {
        model.discoveryRows.first { $0.kind == Self.kind }
    }

    var cards: [Int] { row?.shelf.results.map(\.id) ?? [] }

    private func start(_ kind: MovieDiscoveryShelfKind) -> Int {
        let index = tasks.count
        tasks.append(Task { @MainActor [weak self, model] in
            await model.loadBoundDiscoveryIfNeeded(isSearchFieldFocused: false, kind: kind)
            self?.finished.insert(index)
        })
        return index
    }

    func reproject() async throws {
        let count = source.calls.count
        let task = start(Self.kind)
        try await dataSafetyEventually("A fresh public pool must be projected locally.") {
            self.finished.contains(task) || self.source.calls.count != count
        }
        try #require(source.calls.count == count)
    }

    func open(kind: MovieDiscoveryShelfKind = .personalizedRecommendations) async throws -> Int {
        let index = source.calls.count
        owners[index] = start(kind)
        try await dataSafetyEventually("Open the expected isolated shelf subscription.") {
            self.source.calls.count > index
        }
        try #require(source.calls[index].kind == kind)
        return index
    }

    func value(_ index: Int, ids: [Int] = Array(201..<214),
               stale: Bool = false, partial: Bool = false) throws -> MovieDiscoveryShelfValue {
        let request = source.calls[index].request
        try #require(request.seedPlan.ids == [11, 12])
        // Neither genre is in the profiles. The stronger diversity penalty
        // moves 204 ahead of 203 only in the exploration selection.
        let hits = ids.map { MovieDiscoveryOriginFixture.hit($0, genres: [$0 == 204 ? 16 : 80]) }
        let response = try MovieRecommendationFixture.response([hits], seeds: [11, 12])
        let stored = MovieDiscoveryStoredResponse(response: response, freshness: stale ? .stale : .fresh,
            freshUntil: probe.now.addingTimeInterval(stale ? -1 : 60),
            usableUntil: probe.now.addingTimeInterval(120), isPartial: partial)
        return stored.value(for: request)
    }

    func finish(_ index: Int, _ event: MovieDiscoveryShelfEvent) async throws {
        let task = try #require(owners[index])
        source.send(event, call: index, finish: true)
        try await dataSafetyEventually("The shelf must consume its final event.") { self.finished.contains(task) }
    }

    func present(ids: [Int] = Array(201..<214)) async throws {
        let index = try await open()
        let first = try value(index, ids: ids)
        try await finish(index, .loaded(first))
    }

    func close() {
        model.suspend()
        for task in tasks { task.cancel() }
        for gate in probe.gates.values { gate.release() }
        source.finishAll()
    }
}
