import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieSearchViewModelProgressRaceTests {
    typealias Fixture = MovieDiscoveryProgressTestSupport
    nonisolated enum Change: CaseIterable, Equatable, Sendable { case region, providers, membership, seeds, activation, query, focus }

    @Test func switchingPerspectiveRejectsBothTheHeldPageAndItsLateError() async throws {
        typealias Club = MovieTasteClubFixture
        let window = try MovieSearchClubRaceFixture()
        defer { window.cleanup() }
        try #require(window.movies.movies.first?.tmdbId == 11)
        window.movies.movies[0].ratings = [Club.row(51, Club.strict, 9)]
        window.users.selectedUser = Club.strict
        let gate = SnapshotBuildTestGate()
        window.source.gates[0] = gate
        window.load()
        try await dataSafetyEventually("Hold the initial public club plan.") { gate.isHolding }
        try #require(window.source.calls.first?.request.seedPlan.ids == [11, 12, 13])
        try MovieSearchPerspectiveExamples.select(.personal, model: window.model, collection: window.collection)
        window.load()
        try await dataSafetyEventually("The personal plan must be independent of the held page.") {
            window.source.calls.count == 2
        }
        let request = window.source.calls[1].request
        try #require(request.seedPlan.ids == [11])
        let response = try MovieRecommendationFixture.response([[MovieDiscoveryOriginFixture.hit(401)]], seeds: [11])
        let deadline = window.probe.now.addingTimeInterval(120)
        let stored = MovieDiscoveryStoredResponse(response: response, freshness: .fresh,
            freshUntil: deadline, usableUntil: deadline)
        window.source.send(.loaded(stored.value(for: request)), call: 1, finish: true)
        try await dataSafetyEventually("The new page must appear before the old request returns.") {
            window.completed.contains(1) && window.cards == [401]
        }
        let publication = try #require(window.model.clubCards)
        let old = window.source.calls[0].request
        let obsolete = try MovieRecommendationFixture.response([[MovieDiscoveryOriginFixture.hit(999)]])
        let late = MovieDiscoveryStoredResponse(response: obsolete, freshness: .fresh,
            freshUntil: deadline, usableUntil: deadline)
        window.source.send(.loaded(late.value(for: old)), call: 0)
        window.source.send(.failed(.personalizedRecommendations, message: "Veraltet", fallback: nil),
                           call: 0, finish: true)
        gate.release()
        try await dataSafetyEventually("The obsolete request must finish.") { window.completed.contains(0) }
        #expect(window.model.clubCards == publication)
        #expect(window.clubRow?.phase == .ready)
        #expect(window.clubRow?.errorMessage == nil)
        #expect(window.cards == [401])
        #expect(window.source.calls.count == 2)
    }

    @Test(arguments: Change.allCases)
    func everyPartialPublicationChecksLiveInputContextAndVisibility(_ change: Change) async throws {
        let source = MovieDiscoveryProgressTestSource()
        defer { source.finishAll() }
        let model = Fixture.model(source)
        defer { model.suspend() }
        var context = MovieSearchLifecycleTestSupport.context()
        model.contextProvider = { context }
        model.updateCollection(context: context, watched: [], backlog: [])
        var liveInput = Fixture.input(model)
        var visible = true
        model.discoveryInputProvider = { liveInput }
        model.discoveryVisibilityProvider = { visible }
        let first = Task { await Fixture.load(model) }
        try await dataSafetyEventually("Both rows must start before the live consumer changes.") { source.calls.count == 2 }
        let trending = try #require(source.calls.firstIndex { $0.kind == .trending })
        let popular = try #require(source.calls.firstIndex { $0.kind == .popular })
        source.send(.loaded(Fixture.value(.trending, id: 10)), call: trending, finish: true)
        try await dataSafetyEventually("A valid earlier partial result must be visible first.") {
            model.discoveryStates[.trending]?.phase == .ready
        }
        switch change {
        case .region: liveInput = Fixture.input(model, region: "US")
        case .providers: liveInput = Fixture.input(model, providers: [8])
        case .membership, .seeds:
            let movie = MovieSearchLifecycleTestSupport.movie(id: 42)
            liveInput = MovieSearchDiscoveryInput(request: MovieDiscoveryRequest(
                existingWatched: change == .seeds ? [movie] : [],
                existingBacklog: change == .membership ? [movie] : [],
                localWatchedKeys: [], localBacklogKeys: [], regionCode: "DE"))
        case .activation: context = MovieSearchLifecycleTestSupport.context()
        case .query: model.query = "Andere Suche"
        case .focus: visible = false
        }
        // No collection/preference/focus observer has synchronized the model.
        source.send(.loaded(Fixture.value(.popular, id: 99)), call: popular)
        source.send(.failed(.popular, message: "Veralteter Fehler", fallback: nil), call: popular, finish: true)
        await first.value
        #expect(model.discoveryStates[.popular]?.value == nil)
        #expect(model.discoveryStates[.popular]?.errorMessage == nil)
        #expect(!model.isLoadingDiscovery)
        if change != .query && change != .focus { #expect(model.discoveryRows.isEmpty) }
    }

    @Test func oldPartialEventsAndDeferredCleanupCannotOverwriteANewerRetryLoadingFlag() async throws {
        let source = MovieDiscoveryProgressTestSource(kinds: [.popular])
        let gate = SnapshotBuildTestGate()
        source.gates[0] = gate
        defer { source.finishAll() }
        let model = Fixture.model(source)
        defer { model.suspend() }
        let older = Task { await Fixture.load(model) }
        try await dataSafetyEventually("The older connection must ignore cancellation at its gate.") { gate.isHolding }
        let newer = Task { await Fixture.load(model, force: true, kind: .popular) }
        try await dataSafetyEventually("A newer retry must own the row's loading flag.") { source.calls.count == 2 }
        source.send(.loaded(Fixture.value(.popular, id: 99)), call: 0)
        source.send(.failed(.popular, message: "Veraltet", fallback: nil), call: 0, finish: true)
        gate.release()
        await older.value
        #expect(model.discoveryStates[.popular]?.phase == .loading)
        #expect(model.discoveryStates[.popular]?.value == nil)
        #expect(model.discoveryStates[.popular]?.errorMessage == nil)
        #expect(model.isLoadingDiscovery)
        source.send(.loaded(Fixture.value(.popular, id: 20)), call: 1, finish: true)
        await newer.value
        #expect(model.discoveryShelves.first?.results.map(\.id) == [20])
        #expect(!model.isLoadingDiscovery)
    }

    @Test func groupABARoundTripRejectsOldPartialsEvenWithIdenticalInputAndShelfIDs() async throws {
        let source = MovieDiscoveryProgressTestSource(kinds: [.popular])
        let gate = SnapshotBuildTestGate()
        source.gates[0] = gate
        defer { source.finishAll() }
        let model = Fixture.model(source)
        defer { model.suspend() }
        let firstA = MovieSearchLifecycleTestSupport.context()
        var context = firstA
        model.contextProvider = { context }
        model.updateCollection(context: context, watched: [], backlog: [])
        let old = Task { await Fixture.load(model) }
        try await dataSafetyEventually("The first A activation must be waiting.") { gate.isHolding }
        context = MovieSearchLifecycleTestSupport.context(group: "B")
        model.updateCollection(context: context, watched: [], backlog: [])
        context = MovieSearchLifecycleTestSupport.context()
        #expect(context.groupId == firstA.groupId && context.activationID != firstA.activationID)
        model.updateCollection(context: context, watched: [], backlog: [])
        let current = Task { await Fixture.load(model) }
        try await dataSafetyEventually("Reactivated A must create a new row request.") { source.calls.count == 2 }
        source.send(.loaded(Fixture.value(.popular, id: 99)), call: 0, finish: true)
        gate.release()
        await old.value
        #expect(model.discoveryStates[.popular]?.value == nil)
        #expect(model.discoveryStates[.popular]?.phase == .loading)
        source.send(.loaded(Fixture.value(.popular, id: 20)), call: 1, finish: true)
        await current.value
        #expect(model.discoveryShelves.first?.results.map(\.id) == [20])
        #expect(!model.isLoadingDiscovery)
    }

    @Test func cancellingAWaiterFinishesItsFlagsBeforeANonCooperativeConnectionReturns() async throws {
        let source = MovieDiscoveryProgressTestSource(kinds: [.popular])
        let gate = SnapshotBuildTestGate()
        source.gates[0] = gate
        defer { source.finishAll() }
        let model = Fixture.model(source)
        defer { model.suspend() }
        let old = Task { await Fixture.load(model) }
        try await dataSafetyEventually("The older connection must be held before cancellation.") { gate.isHolding }
        old.cancel()
        try await dataSafetyEventually("Cancellation must finish flags without waiting for the transport gate.") {
            !model.isLoadingDiscovery && model.discoveryStates[.popular]?.wasInterrupted == true
        }
        let current = Task { await Fixture.load(model) }
        try await dataSafetyEventually("Interrupted work must be startable while the cancelled connection is still held.") { source.calls.count == 2 }
        source.send(.loaded(Fixture.value(.popular, id: 99)), call: 0, finish: true)
        gate.release()
        await old.value
        #expect(model.discoveryStates[.popular]?.phase == .loading)
        source.send(.loaded(Fixture.value(.popular, id: 20)), call: 1, finish: true)
        await current.value
        #expect(model.discoveryShelves.first?.results.map(\.id) == [20])
    }

    @Test(arguments: [false, true])
    func actualIsolatedPreferencesAreReadBeforeAnyViewObserverChangesTheInput(changeRegion: Bool) async throws {
        let resources = DataSafetyResources(component: "discovery-live-preferences")
        defer { try? resources.dispose() }
        let preferences = WatchProviderPreferencesStore(defaults: resources.defaults)
        resources.defaults.set("DE", forKey: WatchProvidersRegionSettings.storageKey)
        preferences.setPreferredProviderIDs([8], regionCode: "DE")
        preferences.setPreferredProviderIDs([119], regionCode: "US")
        let collection = MovieSearchCollection(context: MovieSearchLifecycleTestSupport.context())
        let source = MovieDiscoveryProgressTestSource()
        defer { source.finishAll() }
        let model = Fixture.model(source)
        defer { model.suspend() }
        model.contextProvider = { collection.currentContext }
        model.discoveryInputProvider = { collection.discoveryInput(defaults: resources.defaults) }
        model.updateCollection(context: collection.currentContext, watched: [], backlog: [])
        let first = Task { await Fixture.load(model, providers: [8]) }
        try await dataSafetyEventually("Both rows must start against the original isolated preferences.") { source.calls.count == 2 }
        let trending = try #require(source.calls.firstIndex { $0.kind == .trending })
        let popular = try #require(source.calls.firstIndex { $0.kind == .popular })
        source.send(.loaded(Fixture.value(.trending, id: 10)), call: trending, finish: true)
        try await dataSafetyEventually("The original input must first accept a valid partial response.") {
            model.discoveryStates[.trending]?.phase == .ready
        }
        if changeRegion {
            resources.defaults.set("US", forKey: WatchProvidersRegionSettings.storageKey)
        } else {
            preferences.setPreferredProviderIDs([9], regionCode: "DE")
        }
        source.send(.loaded(Fixture.value(.popular, id: 99)), call: popular, finish: true)
        await first.value
        #expect(model.discoveryRows.isEmpty)
        #expect(model.discoveryStates[.popular]?.value == nil)
        #expect(!model.isLoadingDiscovery)
        let input = collection.discoveryInput(defaults: resources.defaults)
        #expect(input.regionCode == (changeRegion ? "US" : "DE"))
        #expect(input.providerIDs == (changeRegion ? [119] : [9]))
    }
}
