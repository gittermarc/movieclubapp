import Foundation
import Testing
@testable import filmfreaks

@MainActor
final class AcceptanceJourneySearch {
    let model: MovieSearchViewModel
    let collection: MovieSearchCollection
    let feedback: MovieFeedbackStore
    let source: AcceptanceJourneyDiscovery

    var value: MovieDiscoveryShelfValue? {
        model.discoveryRows.first { $0.kind == .personalizedRecommendations }?.value
    }

    var cards: [Int] { value?.shelf.results.map(\.id) ?? [] }

    init(_ f: AcceptanceJourneyFixture) async throws {
        let discovery = try #require(f.discovery)
        source = discovery
        let now = f.now
        let cache = f.resources.rootURL.appendingPathComponent("journey-discovery")
        let defaults = f.resources.defaults
        defaults.set("DE", forKey: WatchProvidersRegionSettings.storageKey)
        feedback = MovieFeedbackStore(movies: f.movies, users: f.users,
            disk: MovieFeedbackDisk(root: f.resources.rootURL))
        collection = MovieSearchCollection(store: f.movies, userStore: f.users)
        model = MovieSearchViewModel(existingWatched: [], dependencies: .init(
            searchMoviesPaged: { _, _ in throw TMDbError.requestFailed },
            loadRecentQueries: { [] }, addRecentQuery: { _ in }, clearRecentQueries: {},
            discovery: discovery.client(directory: cache, now: now), now: { now }))
        try await dataSafetyEventually("The selected member must own feedback.") { self.feedback.context != nil }
        let context = try #require(feedback.context)
        await feedback.load(context: context)
        try #require(feedback.state.snapshot != nil && feedback.state.error == nil)
        model.bindDiscovery(to: collection, defaults: defaults, feedback: feedback)
        await load()
    }

    func load() async {
        await model.loadBoundDiscoveryIfNeeded(isSearchFieldFocused: false)
    }

    func rerate(_ f: AcceptanceJourneyFixture) async throws {
        let initial = try #require(value)
        #expect(initial.unfilteredResponse?.results.count == 13)
        #expect(cards.count == 12)
        #expect(Array(cards.prefix(3)) == [203, 201, 202])
        let origins = initial.shelf.origins.filter { $0.movieID == 203 }
        #expect(origins == [
            MovieDiscoveryOrigin(movieID: 203, seedID: 11, source: .recommendations, position: 2),
            MovieDiscoveryOrigin(movieID: 203, seedID: 12, source: .recommendations, position: 2)
        ])
        let common = try MovieSearchPerspectiveExamples.item(model, id: 203)
        #expect(common.explanation?.summary == "Vorgeschlagen zu „Testfilm 11“ und „Testfilm 12“")
        #expect(common.explanation?.details == ["In beiden TMDb-Listen steht der Film auf Platz 2."])
        let before = try #require(initial.rankedRecommendations?.first { $0.result.id == 201 })
        let positive = try #require(before.score)
        #expect(abs(positive - 263.0 / 240.0) < 1e-12)

        let changed = await f.movies.upsertRating(for: MovieTasteClubFixture.id(11),
            rating: MovieTasteClubFixture.row(51, f.member, 1), context: f.movies.ratingWriteContext)
        try #require(changed == .saved)
        await load()
        let current = try #require(value)
        #expect(initial.unfilteredResponse == current.unfilteredResponse)
        #expect(Array(cards.prefix(3)) == [203, 202, 201])
        #expect(!model.acceptsCard(common, action: .detail, context: collection.actionContext))
        let after = try #require(current.rankedRecommendations?.first { $0.result.id == 201 })
        let negative = try #require(after.score)
        #expect(abs(negative - 697.0 / 720.0) < 1e-12)
        #expect(after.testedSources.first?.signal?.negativeCount == 1)
        #expect(after.testedMatches.first?.signal.negativeCount == 1)
        #expect(source.plans == [[11, 12]])
        #expect(source.pages == [11, 12])
    }

    func insert() async throws -> UUID {
        let item = try MovieSearchPerspectiveExamples.item(model, id: 202)
        let context = collection.actionContext
        try #require(model.acceptsCard(item, action: .backlog, context: context))
        let previous = Set(cards)
        let added = try #require(collection.add(MovieSearchMapper.convertToMovie(item.result),
            to: .backlog, actionContext: context))
        try #require(added.didInsert && added.movie.tmdbId == 202)
        #expect(!model.acceptsCard(item, action: .backlog, context: context))
        await load()
        #expect(!cards.contains(202))
        #expect(cards.count == 12 && Set(cards).subtracting(previous).count == 1)
        // A changed backlog may renew the subscription. Its public cache
        // key is unchanged, so there may be no additional page requests.
        #expect(source.plans.allSatisfy { $0 == [11, 12] })
        #expect(source.pages == [11, 12])
        return added.movie.id
    }

    /// The UI has retired the card. Replay the same public hit at the lower
    /// mutation boundary using a new local Movie, with no supplied UUID.
    func replay() throws -> MovieStoreAddResult? {
        let hit = try #require(value?.unfilteredResponse?.results.first { $0.id == 202 })
        return collection.add(MovieSearchMapper.convertToMovie(hit), to: .backlog,
            actionContext: collection.actionContext)
    }
}
