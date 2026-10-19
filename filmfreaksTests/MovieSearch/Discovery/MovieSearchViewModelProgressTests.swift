import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieSearchViewModelProgressTests {
    typealias Fixture = MovieDiscoveryProgressTestSupport

    @Test func aCompletedRowPublishesImmediatelyAndRetryOnlyReloadsItsKind() async throws {
        let source = MovieDiscoveryProgressTestSource()
        defer { source.finishAll() }
        let model = Fixture.model(source)
        defer { model.suspend() }
        model.discoveryScrollPositionID = "trending"
        model.shelfScrollPositionIDs["trending"] = 10
        let initial = Task { await Fixture.load(model) }
        try await dataSafetyEventually("Both independently controlled rows must start.") { source.calls.count == 2 }
        let trending = try #require(source.calls.firstIndex { $0.kind == .trending })
        let popular = try #require(source.calls.firstIndex { $0.kind == .popular })
        source.send(.loaded(Fixture.value(.trending, id: 10)), call: trending, finish: true)
        try await dataSafetyEventually("The first completed row must appear while popular still waits.") {
            model.discoveryStates[.trending]?.phase == .ready
        }
        #expect(model.discoveryRows.map(\.kind) == [.trending, .popular])
        #expect(model.discoveryStates[.popular]?.phase == .loading)
        #expect(model.isLoadingDiscovery)
        #expect(model.discoveryShelves.first?.results.map(\.id) == [10])
        source.send(.failed(.popular, message: "Lokaler Teilfehler", fallback: nil), call: popular, finish: true)
        await initial.value
        #expect(model.discoveryStates[.popular]?.phase == .failed)
        #expect(model.discoveryStates[.popular]?.errorMessage == "Lokaler Teilfehler")
        #expect(model.discoveryStates[.trending]?.phase == .ready)
        let retry = Task { await Fixture.load(model, force: true, kind: .popular) }
        try await dataSafetyEventually("The header retry must start only the failed kind.") { source.calls.count == 3 }
        #expect(source.calls[2].kind == .popular && source.calls[2].force)
        #expect(model.discoveryStates[.trending]?.value?.shelf.results.map(\.id) == [10])
        source.send(.loaded(Fixture.value(.popular, id: nil)), call: 2, finish: true)
        await retry.value
        #expect(model.discoveryStates[.popular]?.phase == .empty)
        #expect(model.discoveryStates[.popular]?.errorMessage == nil)

        let refresh = Task { await Fixture.load(model, force: true) }
        try await dataSafetyEventually("A deliberate global refresh must start both kinds.") { source.calls.count == 5 }
        #expect(model.discoveryStates[.trending]?.phase == .refreshing)
        #expect(model.discoveryStates[.trending]?.value?.shelf.results.map(\.id) == [10])
        #expect(model.discoveryStates[.popular]?.phase == .refreshing)
        #expect(model.discoveryScrollPositionID == "trending")
        #expect(model.shelfScrollPositionIDs["trending"] == 10)
        for index in 3...4 {
            let kind = source.calls[index].kind
            source.send(.loaded(Fixture.value(kind, id: index + 20)), call: index, finish: true)
        }
        await refresh.value
        await Fixture.load(model)
        #expect(source.calls.count == 5)
        #expect(!model.isLoadingDiscovery)
        #expect(model.discoveryRows.map(\.id) == ["trending", "popular"])
    }

    @Test func staleContentSurvivesFailureWithoutAnAutomaticRevalidationLoop() async throws {
        let source = MovieDiscoveryProgressTestSource(kinds: [.popular])
        defer { source.finishAll() }
        var now = Fixture.date
        let model = Fixture.model(source, now: { now })
        defer { model.suspend() }
        let initial = Task { await Fixture.load(model) }
        try await dataSafetyEventually("The locally controlled row must start.") { source.calls.count == 1 }
        let cached = Fixture.value(.popular, id: 10, stale: true, usableUntil: now.addingTimeInterval(20))
        source.send(.cached(cached, revalidating: true), call: 0)
        try await dataSafetyEventually("Stale cards must appear before revalidation finishes.") {
            model.discoveryStates[.popular]?.phase == .refreshing && model.discoveryShelves.first?.results.map(\.id) == [10]
        }
        source.send(.failed(.popular, message: "Lokal offline", fallback: cached), call: 0, finish: true)
        await initial.value
        #expect(model.discoveryStates[.popular]?.phase == .failed)
        #expect(model.discoveryShelves.first?.results.map(\.id) == [10])
        for _ in 0..<3 { await Fixture.load(model) }
        model.suspend()
        model.resume()
        await Fixture.load(model)
        #expect(source.calls.count == 1)
        now = now.addingTimeInterval(21)
        #expect(model.discoveryRows.first?.value == nil)
        #expect(model.discoveryShelves.first?.results.isEmpty == true)
        let retry = Task { await Fixture.load(model, force: true, kind: .popular) }
        try await dataSafetyEventually("Only explicit retry may restart the failed stale row.") { source.calls.count == 2 }
        #expect(model.discoveryStates[.popular]?.value == nil)
        source.send(.loaded(Fixture.value(.popular, id: 20)), call: 1, finish: true)
        await retry.value
        #expect(model.discoveryStates[.popular]?.phase == .ready)
    }

    @Test func suspendResumeRestartsOnlyTheInterruptedRowAndPreservesScrollAnchors() async throws {
        let source = MovieDiscoveryProgressTestSource()
        defer { source.finishAll() }
        let model = Fixture.model(source)
        defer { model.suspend() }
        model.discoveryScrollPositionID = "popular"
        model.shelfScrollPositionIDs["trending"] = 10
        let first = Task { await Fixture.load(model) }
        try await dataSafetyEventually("Both rows must start before suspension.") { source.calls.count == 2 }
        let trending = try #require(source.calls.firstIndex { $0.kind == .trending })
        let popular = try #require(source.calls.firstIndex { $0.kind == .popular })
        source.send(.loaded(Fixture.value(.trending, id: 10)), call: trending, finish: true)
        try await dataSafetyEventually("One row must complete before suspension.") { model.discoveryStates[.trending]?.phase == .ready }
        model.suspend()
        #expect(!model.isLoadingDiscovery)
        #expect(model.discoveryStates[.popular]?.wasInterrupted == true)
        #expect(model.discoveryStates[.trending]?.wasInterrupted == false)
        model.resume()
        let resumed = Task { await Fixture.load(model) }
        try await dataSafetyEventually("Resume must only restart the unfinished row.") { source.calls.count == 3 }
        #expect(source.calls[2].kind == .popular)
        source.send(.failed(.popular, message: "Verspäteter alter Fehler", fallback: nil), call: popular, finish: true)
        await first.value
        #expect(model.discoveryStates[.popular]?.phase == .loading)
        #expect(model.discoveryStates[.popular]?.errorMessage == nil)
        source.send(.loaded(Fixture.value(.popular, id: 20)), call: 2, finish: true)
        await resumed.value
        #expect(model.discoveryShelves.map { $0.results.map(\.id) } == [[10], [20]])
        #expect(model.discoveryScrollPositionID == "popular")
        #expect(model.shelfScrollPositionIDs["trending"] == 10)
        model.suspend()
        model.resume()
        await Fixture.load(model)
        #expect(source.calls.count == 3)
    }

    @Test func anInterruptedExplicitRefreshContinuesEvenWhenItsDisplayedCacheIsFresh() async throws {
        let source = MovieDiscoveryProgressTestSource(kinds: [.popular])
        defer { source.finishAll() }
        let model = Fixture.model(source)
        defer { model.suspend() }
        let fresh = Fixture.value(.popular, id: 10)
        let initial = Task { await Fixture.load(model) }
        try await dataSafetyEventually("The initial row must start.") { source.calls.count == 1 }
        source.send(.loaded(fresh), call: 0, finish: true)
        await initial.value
        let refreshing = Task { await Fixture.load(model, force: true) }
        try await dataSafetyEventually("The explicit refresh must start.") { source.calls.count == 2 }
        source.send(.cached(fresh, revalidating: true), call: 1)
        try await dataSafetyEventually("Fresh cards must remain during a held explicit refresh.") {
            model.discoveryStates[.popular]?.revalidationPending == true
        }
        model.suspend()
        #expect(!model.isLoadingDiscovery)
        #expect(model.discoveryShelves.first?.results.map(\.id) == [10])
        model.resume()
        let resumed = Task { await Fixture.load(model) }
        try await dataSafetyEventually("Resume must continue the interrupted network intent, not stop at fresh cache.") { source.calls.count == 3 }
        #expect(source.calls.map(\.force) == [false, true, true])
        source.send(.loaded(Fixture.value(.popular, id: 20)), call: 2, finish: true)
        await resumed.value
        await refreshing.value
        #expect(model.discoveryShelves.first?.results.map(\.id) == [20])
        #expect(!model.discoveryNeedsRevalidation)
        await Fixture.load(model)
        #expect(source.calls.count == 3)
    }

    @Test func allSixRowsKeepTheirCanonicalIDsWhenTheLastKindFinishesFirst() async throws {
        let source = MovieDiscoveryProgressTestSource(kinds: Array(MovieDiscoveryShelfKind.allCases.reversed()))
        defer { source.finishAll() }
        let model = Fixture.model(source)
        defer { model.suspend() }
        let task = Task { await Fixture.load(model) }
        try await dataSafetyEventually("All six row consumers must be created independently.") { source.calls.count == 6 }
        let ids = MovieDiscoveryShelfKind.allCases.map(\.rawValue)
        #expect(model.discoveryRows.map(\.id) == ids)
        let popular = try #require(source.calls.firstIndex { $0.kind == .popular })
        source.send(.loaded(Fixture.value(.popular, id: 90)), call: popular, finish: true)
        try await dataSafetyEventually("The last kind must publish before earlier kinds complete.") {
            model.discoveryStates[.popular]?.phase == .ready
        }
        #expect(model.discoveryRows.map(\.id) == ids)
        #expect(model.discoveryStates[.personalizedRecommendations]?.phase == .loading)
        #expect(model.isLoadingDiscovery)
        for index in source.calls.indices where index != popular {
            source.send(.loaded(Fixture.value(source.calls[index].kind, id: nil)), call: index, finish: true)
        }
        await task.value
        #expect(model.discoveryRows.map(\.id) == ids)
        #expect(model.discoveryRows.filter { $0.phase == .empty }.count == 5)
        #expect(!model.isLoadingDiscovery)
    }
}
