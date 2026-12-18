import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieSearchViewModelPersistentDiscoveryTests {
    typealias Fixture = MovieSearchLifecycleTestSupport

    @Test func equalPlansChangePersonalRankingAndReasonsWithoutAnotherSubscription() async throws {
        typealias Example = MovieSearchPerspectiveExamples
        let transport = MovieSearchClubTestTransport()
        let window = try MovieSearchClubTestWindow(transport)
        defer { window.close() }
        Example.prepare(window.movies, window.users)
        let model = window.model
        await window.load()
        let initial = try #require(window.row?.value)
        #expect(model.perspective == .club)
        #expect(window.ranked.map(\.result.id) == [201, 202])
        #expect(window.ranked.first?.testedMatches.first?.signal.hasConflict == true)
        let club = try Example.item(model, id: 202)
        #expect(club.explanation?.summary == "TMDb empfiehlt den Film zu „Testfilm 12“")

        try await Example.choose(.personal, in: window)
        #expect(window.row?.value?.unfilteredResponse == initial.unfilteredResponse)
        #expect(window.row?.value?.freshUntil == initial.freshUntil)
        #expect(window.ranked.map(\.result.id) == [202, 201])
        let mira = try #require(window.ranked.first)
        // Mean 7, equal source contribution 1 + 1/18, drama adds (2/4)/9 × 0.5 × 0.3.
        let score = try #require(mira.score)
        #expect(abs(score - 383.0 / 360.0) < 1e-12)
        #expect(mira.testedMatches.first?.signal.audienceCount == 1)
        #expect(mira.testedMatches.first?.facts.map(\.feature) == [.genre(18)])
        let personal = try Example.item(model, id: 202)
        #expect(personal.explanation?.summary == "Vorgeschlagen zu „Testfilm 12“")
        #expect(personal.explanation?.details.isEmpty == true)

        window.users.selectedUser = MovieTasteClubFixture.strict
        #expect(model.perspective == .club)
        await window.load()
        try await Example.choose(.personal, in: window)
        #expect(window.ranked.map(\.result.id) == [201, 202])
        #expect(window.ranked.first?.testedMatches.first?.facts.map(\.feature) == [.genre(28)])
        #expect(window.ranked.first?.testedMatches.first?.signal.audienceCount == 1)
        #expect(window.ranked.last?.testedMatches.first?.signal.negativeCount == 1)
        #expect(window.row?.value?.unfilteredResponse == initial.unfilteredResponse)
        #expect(transport.plans == [[11, 12]])
        #expect(transport.calls == [11, 12])
    }

    @Test func interruptedDiscoveryClearsLoadingAndRetriesWithoutReloadingCompletedShelves() async throws {
        let gate = SnapshotBuildTestGate()
        defer { gate.release() }
        var calls = 0
        let model = Fixture.model(discovery: { _, _ in
            calls += 1
            let call = calls
            if call == 1 { await gate.wait() }
            return Fixture.shelves(id: call)
        })
        model.discoveryScrollPositionID = "popular"
        model.shelfScrollPositionIDs["popular"] = 10
        let first = Task { await Fixture.load(model) }
        try await dataSafetyEventually("The injected request must reach its suspension gate.") { gate.isHolding }
        model.suspend()
        #expect(!model.isLoadingDiscovery)
        #expect(model.discoveryScrollPositionID == "popular")
        #expect(model.shelfScrollPositionIDs["popular"] == 10)
        model.resume()
        await Fixture.load(model)
        #expect(model.discoveryShelves.first?.results.map(\.id) == [2])
        gate.release()
        await first.value
        #expect(!model.isLoadingDiscovery)
        model.suspend()
        model.resume()
        await Fixture.load(model)
        #expect(calls == 2)
        #expect(model.discoveryShelves.first?.results.map(\.id) == [2])
    }

    @Test func providerAndRegionChangesInvalidateHiddenShelvesAndRejectOlderCompletions() async throws {
        let gate = SnapshotBuildTestGate()
        defer { gate.release() }
        var requests: [MovieDiscoveryRequest] = []
        let model = Fixture.model(discovery: { request, _ in
            requests.append(request)
            if request.preferredProviderIDs == [8] { await gate.wait() }
            return Fixture.shelves(id: request.preferredProviderIDs.first ?? 0)
        })
        let first = Task { await Fixture.load(model, providers: [8]) }
        try await dataSafetyEventually("The injected request must reach its suspension gate.") { gate.isHolding }
        await Fixture.load(model, region: "US", providers: [9], query: "Hidden")
        #expect(!model.isLoadingDiscovery)
        #expect(model.discoveryShelves.isEmpty)
        #expect(requests.count == 1)
        await Fixture.load(model, region: "US", providers: [9])
        #expect(model.discoveryShelves.first?.results.map(\.id) == [9])
        gate.release()
        await first.value
        #expect(model.discoveryShelves.first?.results.map(\.id) == [9])
        #expect(requests.last?.regionCode == "US")
        #expect(requests.last?.preferredProviderIDs == [9])
    }

    @Test func collectionAddDeleteAndMoveUseCurrentMembershipAndIgnoreLegacyLocalCopies() async {
        let context = Fixture.context()
        var requests: [MovieDiscoveryRequest] = []
        let movie = Fixture.movie(id: 1)
        let model = Fixture.model(discovery: { request, _ in
            requests.append(request)
            return Fixture.shelves(id: 2)
        })
        model.updateCollection(context: context, watched: [], backlog: [])
        await Fixture.load(model)
        model.updateCollection(context: context, watched: [], backlog: [movie])
        #expect(model.backlogKeys == [MovieSearchMapper.key(for: movie)])
        await Fixture.load(model)
        model.updateCollection(context: context, watched: [movie], backlog: [])
        #expect(model.backlogKeys.isEmpty)
        #expect(model.watchedKeys == [MovieSearchMapper.key(for: movie)])
        await Fixture.load(model)
        model.updateCollection(context: context, watched: [], backlog: [])
        #expect(model.watchedKeys.isEmpty && model.backlogKeys.isEmpty)
        await model.loadDiscoveryIfNeeded(query: "", isSearchFieldFocused: false,
            localWatchedKeys: ["obsolete|2024"], localBacklogKeys: ["obsolete|2024"], regionCode: "DE")
        #expect(requests.count == 4)
        #expect(requests[1].existingBacklog.map(\.tmdbId) == [1])
        #expect(requests[2].existingWatched.map(\.tmdbId) == [1])
        #expect(requests.last?.existingWatched.isEmpty == true)
        #expect(requests.last?.localWatchedKeys.isEmpty == true)
        #expect(requests.last?.localBacklogKeys.isEmpty == true)
    }

    @Test func ratingsInvalidateOnlyWhenExistingRecommendationSeedChoiceChanges() async {
        let context = Fixture.context()
        var watched = (1...6).map { id -> Movie in
            var movie = Fixture.movie(id: id)
            movie.watchedDate = Date(timeIntervalSince1970: Double(10 - id))
            return movie
        }
        watched[3].ratings = [Rating(reviewerName: "Marc", scores: [:], fazitScore: 9)]
        watched[4].ratings = [Rating(reviewerName: "Marc", scores: [:], fazitScore: 8)]
        var calls = 0
        let model = Fixture.model(discovery: { _, _ in calls += 1; return Fixture.shelves(id: calls) })
        model.updateCollection(context: context, watched: watched, backlog: [])
        await Fixture.load(model)
        watched[0].ratings = [Rating(reviewerName: "Marc", scores: [:], comment: "Text only")]
        model.updateCollection(context: context, watched: watched, backlog: [])
        await Fixture.load(model)
        #expect(calls == 1)
        watched[5].ratings = [Rating(reviewerName: "Marc", scores: [:], fazitScore: 10)]
        model.updateCollection(context: context, watched: watched, backlog: [])
        await Fixture.load(model)
        #expect(calls == 2)
    }

    @Test func delayedDiscoveryCannotPopulateReactivatedA() async throws {
        let gate = SnapshotBuildTestGate()
        defer { gate.release() }
        var calls = 0
        let model = Fixture.model(discovery: { _, _ in
            calls += 1
            let call = calls
            if call == 1 { await gate.wait() }
            return Fixture.shelves(id: call)
        })
        model.updateCollection(context: Fixture.context(), watched: [], backlog: [])
        let first = Task { await Fixture.load(model) }
        try await dataSafetyEventually("The injected request must reach its suspension gate.") { gate.isHolding }
        model.updateCollection(context: Fixture.context(group: "B"), watched: [], backlog: [])
        model.updateCollection(context: Fixture.context(group: "A"), watched: [], backlog: [])
        await Fixture.load(model)
        gate.release()
        await first.value
        #expect(model.discoveryShelves.first?.results.map(\.id) == [2])
        #expect(!model.isLoadingDiscovery)
    }

    @Test func liveContextGateRejectsDiscoveryBeforeCollectionObserverRuns() async throws {
        let gate = SnapshotBuildTestGate()
        defer { gate.release() }
        var context = Fixture.context()
        let model = Fixture.model(discovery: { _, _ in
            await gate.wait()
            return Fixture.shelves(id: 99)
        })
        model.contextProvider = { context }
        model.updateCollection(context: context, watched: [], backlog: [])
        let first = Task { await Fixture.load(model) }
        try await dataSafetyEventually("Discovery must start before the live activation changes.") { gate.isHolding }
        context = Fixture.context(group: "B")
        gate.release()
        await first.value
        #expect(model.discoveryShelves.isEmpty)
        #expect(!model.isLoadingDiscovery)
    }

    @Test func interruptedCacheRevalidationRetainsShelvesAndResumesOnlyRefresh() async throws {
        let gate = SnapshotBuildTestGate()
        defer { gate.release() }
        var forces: [Bool] = []
        let model = Fixture.model(discovery: { _, force in
            forces.append(force)
            let call = forces.count
            if call == 2 { await gate.wait() }
            return Fixture.shelves(id: call, stale: call == 1)
        })
        let first = Task { await Fixture.load(model) }
        try await dataSafetyEventually("Stale cache must be visible while its revalidation is held.") {
            gate.isHolding && model.discoveryShelves.first?.results.map(\.id) == [1]
        }
        let oldRefresh = try #require(model.discoveryTasks[.popular])
        model.suspend()
        #expect(model.discoveryShelves.first?.results.map(\.id) == [1])
        #expect(!model.isLoadingDiscovery)
        model.resume()
        await Fixture.load(model)
        gate.release()
        await oldRefresh.value
        await first.value
        #expect(forces == [false, true, true])
        #expect(model.discoveryShelves.first?.results.map(\.id) == [3])
        #expect(!model.discoveryNeedsRevalidation)
    }
}
