import Foundation
import Testing
@testable import filmfreaks

extension MovieSearchViewModelPersistentDiscoveryTests {
    private typealias Example = MovieSearchPerspectiveExamples
    private typealias Club = MovieTasteClubFixture

    @Test func changedSeedsOnlyFetchTheRecommendationRowAndReturnThroughCache() async throws {
        let transport = MovieSearchClubTestTransport()
        let window = try MovieSearchClubTestWindow(transport, includePopular: true)
        defer { window.close() }
        window.users.users = [Club.strict, Club.generous]
        window.users.selectedUser = Club.strict
        try #require(window.movies.movies.map(\.tmdbId) == [11, 12, 13])
        window.movies.movies[0].ratings.append(Club.row(52, Club.generous, 3))
        window.movies.movies[1].ratings.append(Club.row(56, Club.generous, 9))
        let model = window.model
        await window.load()
        let initial = try #require(window.row?.value)
        let popular = try #require(model.discoveryStates[.popular])
        model.discoveryScrollPositionID = "popular"
        model.shelfScrollPositionIDs["popular"] = 301
        let previous = try #require(model.clubCards)
        model.updateShelfAnchor(202, for: Example.kind, cards: previous, context: window.collection.actionContext)
        model.toggleClubMode(from: .standard, context: window.collection.actionContext)

        try await Example.choose(.personal, in: window)
        #expect(model.clubMode == .explore)
        #expect(model.clubCards?.plan.ids == [11])
        #expect(window.ranked.map(\.result.id) == [201])
        #expect(transport.plans == [[11, 12, 13], [11]])
        #expect(model.discoveryStates[.popular] == popular)
        model.updateShelfAnchor(nil, for: .popular, cards: previous, context: window.collection.actionContext)
        #expect(model.shelfScrollPositionIDs["popular"] == 301)
        let active = try #require(model.clubCards)
        model.updateShelfAnchor(201, for: Example.kind, cards: active, context: window.collection.actionContext)
        model.suspend()
        model.resume()
        await window.load()
        #expect(model.perspective == .personal)
        #expect(model.clubMode == .explore)
        #expect(model.shelfScrollPositionIDs[Example.kind.rawValue] == 201)
        #expect(transport.subscriptions.count == 3)

        try await Example.choose(.club, in: window)
        #expect(window.row?.value?.unfilteredResponse == initial.unfilteredResponse)
        model.updateShelfAnchor(201, for: Example.kind, cards: active, context: window.collection.actionContext)
        #expect(model.shelfScrollPositionIDs[Example.kind.rawValue] == 202)
        try await Example.choose(.personal, in: window)
        #expect(model.shelfScrollPositionIDs[Example.kind.rawValue] == 201)
        #expect(transport.calls == [11, 12, 13, 11])

        window.users.selectedUser = Club.generous
        #expect(model.perspective == .club)
        #expect(model.shelfScrollPositionIDs[Example.kind.rawValue] == nil)
        await window.load()
        try await Example.choose(.personal, in: window)
        #expect(model.clubCards?.plan.ids == [12])
        #expect(window.ranked.map(\.result.id) == [202])
        #expect(transport.calls == [11, 12, 13, 11, 12])
        #expect(model.discoveryScrollPositionID == "popular")
        #expect(model.shelfScrollPositionIDs["popular"] == 301)
        #expect(model.discoveryStates[.popular] == popular)
        #expect(transport.popularCalls == 1)
        #expect(transport.subscriptions.filter { $0 == .popular }.count == 1)
    }

    @Test(arguments: [false, true])
    func personalAbsenceKeepsAVisibleWayBackAndCannotBorrowClubCards(profileMissing: Bool) async throws {
        let transport = MovieSearchClubTestTransport()
        let window = try MovieSearchClubTestWindow(transport, includePopular: true)
        defer { window.close() }
        window.users.selectedUser = profileMissing ? nil : Club.quiet
        try #require(window.movies.movies.first?.tmdbId == 11)
        window.movies.movies[0].ratings.append(Club.row(90, Club.quiet, nil, comment: "Noch einmal"))
        let model = window.model
        await window.load()
        let initial = try #require(window.row?.value)
        let popular = try #require(model.discoveryStates[.popular])
        let context = window.collection.actionContext
        let old = try Example.item(model, id: 201)
        try await Example.choose(.personal, in: window)
        let issue: MoviePersonalRecommendationIssue = profileMissing ? .missingProfile : .missingSeeds
        #expect(model.clubCards?.personalIssue == issue)
        #expect(model.clubCards?.plan.ids == [])
        #expect(window.row?.shelf.results.isEmpty == true)
        #expect(window.row?.isBusy == false)
        #expect(!model.acceptsCard(old, action: .detail, context: context))
        await window.load(force: true, kind: Example.kind)
        #expect(model.perspective == .personal)
        #expect(model.clubCards?.personalIssue == issue)
        #expect(transport.plans == [[11, 12, 13]])
        #expect(model.discoveryStates[.popular] == popular)
        try await Example.choose(.club, in: window)
        #expect(model.clubCards?.personalIssue == nil)
        #expect(window.row?.value?.unfilteredResponse == initial.unfilteredResponse)
        #expect(transport.calls == [11, 12, 13])
        #expect(transport.popularCalls == 1)
    }

    @Test func sameStoresKeepTwoWindowsIndependentAndNeverReviveOldMenuActions() async throws {
        let transport = MovieSearchClubTestTransport()
        let window = try MovieSearchClubTestWindow(transport)
        defer { window.close() }
        Example.prepare(window.movies, window.users)
        let model = window.model
        let second = MovieSearchViewModel(existingWatched: [], dependencies: model.dependencies)
        defer { second.suspend() }
        let collection = MovieSearchCollection(store: window.movies, userStore: window.users)
        second.bindDiscovery(to: collection, defaults: window.store.defaults)
        await window.load()
        await second.loadBoundDiscoveryIfNeeded(isSearchFieldFocused: false)
        let otherCards = try #require(second.clubCards)
        let other = try Example.item(second, id: 202)
        let context = window.collection.actionContext
        model.toggleClubMode(from: .standard, context: context)
        try await Example.choose(.personal, in: window)
        let original = try #require(model.clubCards)
        let card = try Example.item(model, id: 202)
        #expect(model.acceptsCard(card, action: .similar, context: context))
        try await Example.choose(.club, in: window)
        #expect(!model.acceptsCard(card, action: .similar, context: context))
        try await Example.choose(.personal, in: window)
        let current = try Example.item(model, id: 202)
        #expect(card.result == current.result)
        #expect(card.explanation == current.explanation)
        for action in [MovieSearchDiscoveryAction.detail, .similar, .backlog, .watched] {
            #expect(!model.acceptsCard(card, action: action, context: context))
            #expect(model.acceptsCard(current, action: action, context: context))
        }
        let obsolete = model.selectPerspective(.club, from: original, context: context)
        #expect(!obsolete)
        model.toggleClubMode(from: .explore, context: context)
        model.toggleClubMode(from: .standard, context: context)
        #expect(!model.acceptsCard(current, action: .detail, context: context))
        #expect(model.perspective == .personal)
        #expect(model.clubMode == .explore)
        #expect(second.perspective == .club)
        #expect(second.clubMode == .standard)
        #expect(second.clubCards == otherCards)
        #expect(second.acceptsCard(other, action: .detail, context: collection.actionContext))
        #expect(transport.calls == [11, 12])
    }
}
