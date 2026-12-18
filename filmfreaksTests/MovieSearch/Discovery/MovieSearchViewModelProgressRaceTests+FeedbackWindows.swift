import Testing
@testable import filmfreaks

extension MovieSearchViewModelProgressRaceTests {
    @Test func unreadableFeedbackBlocksOnlyRecommendationsUntilTheLocalRetryReturns() async throws {
        let rig = try MovieFeedbackTestRig()
        defer { rig.dispose() }
        rig.movies.movies = MovieSearchPerspectiveExamples.sharedPlan
        do {
            let beforeLaunch = rig.makeStore()
            let profile = try await rig.loadedContext(beforeLaunch)
            let saved = await beforeLaunch.hide(movieID: 201, context: profile)
            try #require(saved != nil)
        }
        rig.files.arm(.failRead)
        let store = rig.makeStore()
        let profile = try #require(store.context)
        try await dataSafetyEventually("The fresh owner must expose the failed initial read.") {
            store.state.error != nil
        }
        let window = MovieSearchFeedbackWindow(rig, store, popular: true)
        defer { window.close() }
        try await window.present(ids: [201, 202])
        #expect(window.cards.isEmpty)
        #expect(!window.model.discoveryFeedback.isReady)
        let popular = try await window.open(kind: .popular)
        try await window.finish(popular, .loaded(Fixture.value(.popular, id: 201)))
        let row = try #require(window.model.discoveryRows.first { $0.kind == .popular })
        let result = try #require(row.shelf.results.first)
        let ordinary = MovieSearchDiscoveryItem(result, row: row, club: window.model.clubCards)
        let action = window.collection.actionContext
        #expect(!window.model.acceptsCard(ordinary, action: .hide, context: action))
        #expect(window.model.acceptsCard(ordinary, action: .detail, context: action))
        rig.files.arm(.holdRead)
        let retry = Task { @MainActor in await store.retry(context: profile) }
        try await rig.files.gate.whileHeld(operation: retry) {
            #expect(window.cards.isEmpty)
            #expect(!window.model.discoveryFeedback.isReady)
            #expect(window.probe.memberships.isEmpty)
        }
        try await dataSafetyEventually("Retry must publish only the filtered cards.") { window.cards == [202] }
        #expect(store.state.error == nil)
        #expect(window.model.acceptsCard(ordinary, action: .detail, context: action))
        #expect(window.model.discoveryRows.first { $0.kind == .popular }?.shelf.results.map(\.id) == [201])
        #expect(window.source.calls.count == 2)
    }

    @Test func bothWindowsPromoteTheThirteenthMovieOnlyAfterConfirmedStorage() async throws {
        let rig = try MovieFeedbackTestRig()
        defer { rig.dispose() }
        rig.movies.movies = MovieSearchPerspectiveExamples.sharedPlan
        let store = rig.makeStore()
        let profile = try await rig.loadedContext(store)
        let first = MovieSearchFeedbackWindow(rig, store)
        let second = MovieSearchFeedbackWindow(rig, store)
        defer { first.close(); second.close() }
        try await first.present()
        try await second.present()
        let original = Array(201..<213)
        let promoted = Array(202..<214)
        try #require(first.cards == original)
        try #require(second.cards == original)
        let publicPool = try #require(first.row?.value?.unfilteredResponse)
        #expect(publicPool.results.map(\.id) == Array(201..<214))
        let context = first.collection.actionContext
        let card = try MovieSearchPerspectiveExamples.item(first.model, id: 201)
        #expect(first.model.acceptsCard(card, action: .hide, context: context))

        rig.files.arm(.holdAfterWrite)
        let hiding = Task { @MainActor in return await store.hide(movieID: 201, context: profile) }
        let confirmed = try await rig.files.gate.whileHeld(operation: hiding) {
            #expect(store.state.isWriting)
            #expect(first.cards == original)
            #expect(second.cards == original)
        }
        let entry = try #require(confirmed)
        #expect(!first.model.acceptsCard(card, action: .hide, context: context))
        try await dataSafetyEventually("Both windows must fill the vacated slot from their own full pool.") {
            first.cards == promoted && second.cards == promoted
        }
        #expect(first.row?.value?.unfilteredResponse == publicPool)
        #expect(second.row?.value?.unfilteredResponse == publicPool)
        first.model.toggleClubMode(from: .standard, context: context)
        #expect(first.model.clubMode == .explore)
        #expect(Array(first.cards.prefix(3)) == [202, 204, 203])
        #expect(Set(first.cards) == Set(promoted))
        try MovieSearchPerspectiveExamples.select(.personal, model: second.model, collection: second.collection)
        try await second.reproject()
        #expect(second.cards == promoted)
        second.model.toggleClubMode(from: .standard, context: second.collection.actionContext)
        #expect(second.model.clubMode == .explore)
        #expect(Array(second.cards.prefix(3)) == [202, 204, 203])
        #expect(Set(second.cards) == Set(promoted))
        let restored = await store.undo(entry, context: profile)
        try #require(restored)
        try await dataSafetyEventually("Undo must also reach the two exploration selections.") {
            first.cards.contains(201) && second.cards.contains(201)
        }
        #expect(first.source.calls.count == 1)
        #expect(second.source.calls.count == 1)
    }

    @Test func aFailedWriteKeepsTheLastCardAndRetryCanEmptyTheShelfWithoutARequest() async throws {
        let rig = try MovieFeedbackTestRig()
        defer { rig.dispose() }
        rig.movies.movies = MovieSearchPerspectiveExamples.sharedPlan
        let store = rig.makeStore()
        let profile = try await rig.loadedContext(store)
        let window = MovieSearchFeedbackWindow(rig, store)
        defer { window.close() }
        try await window.present(ids: [201])
        let original = try MovieSearchPerspectiveExamples.item(window.model, id: 201)
        let action = window.collection.actionContext
        rig.files.arm(.failWrite)
        let failed = await store.hide(movieID: 201, context: profile)
        #expect(failed == nil)
        #expect(store.state.error != nil)
        #expect(window.cards == [201])
        await store.retry(context: profile)
        let first = try #require(store.entries.first)
        try await dataSafetyEventually("The final card disappears after a successful retry.") {
            window.row?.phase == .empty && window.cards.isEmpty
        }
        let restored = await store.undo(first, context: profile)
        try #require(restored)
        try await dataSafetyEventually("The empty presentation must retain its raw pool.") {
            window.row?.phase == .ready && window.cards == [201]
        }
        #expect(!window.model.acceptsCard(original, action: .hide, context: action))
        let hidden = await store.hide(movieID: 201, context: profile)
        let second = try #require(hidden)
        #expect(first.changeID != second.changeID)
        let oldUndo = await store.undo(first, context: profile)
        #expect(!oldUndo)
        #expect(store.entries == [second])
        try await dataSafetyEventually("A stale undo must not revive the new hide.") {
            window.row?.phase == .empty && window.cards.isEmpty
        }
        #expect(window.source.calls.count == 1)
    }
}
