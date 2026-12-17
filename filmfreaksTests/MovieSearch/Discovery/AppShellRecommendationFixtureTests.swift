#if DEBUG
import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct AppShellRecommendationFixtureTests {
    private typealias DataSet = AppShellUITestRecommendationData
    private let group = AppShellUITestFixture.groupA

    @Test func aConfirmedEmptyHistorySurvivesASecondPreparationOfTheSession() throws {
        let files = try resources()
        defer { try? files.dispose() }
        try prepare(files.rootURL, files.persistence)
        let original = try files.persistence.loadMoviesStrict(groupId: group)
        #expect(original.map(\.tmdbId) == [950_001, 950_002, 950_003])
        try files.persistence.saveMoviesImmediately([], groupId: group)
        files.persistence.saveUsers([], groupId: group)
        files.persistence.flushPendingWritesForTesting()
        let reopened = PersistenceManager(baseDir: files.rootURL, userDefaults: files.defaults)
        try prepare(files.rootURL, reopened)
        let after = try reopened.loadMoviesStrict(groupId: group)
        #expect(after.isEmpty)
        #expect(reopened.loadUsers(groupId: group).isEmpty)
    }

    @Test func theShellServiceSupportsBothModesAndBacklogEnrichmentLocally() async throws {
        let files = try resources()
        defer { try? files.dispose() }
        try prepare(files.rootURL, files.persistence)
        let source = AppShellUITestRecommendations(root: files.rootURL)
        let store = MovieStore(useCloud: false, dependencies: MovieStoreDependencies(
            persistence: files.persistence, defaults: files.defaults, networkIsAvailable: { false },
            automaticallyStartCloudSync: false, quickAddEnrichmentQueue: source.quickAddQueue(),
            quickAddNow: { DataSet.now }))
        let users = UserStore(useCloud: false, persistence: files.persistence, defaults: files.defaults)
        users.activate(context: store.ratingWriteContext)
        let collection = MovieSearchCollection(store: store, userStore: users)
        let model = source.makeModel(movies: store.movies, backlog: store.backlogMovies)
        defer { model.suspend() }
        model.bindDiscovery(to: collection, defaults: files.defaults)
        await model.loadBoundDiscoveryIfNeeded(isSearchFieldFocused: false)
        let initial = Array(951_001..<951_013)
        #expect(order(model) == initial)
        let context = collection.actionContext
        model.toggleClubMode(from: .standard, context: context)
        var varied = initial
        varied.swapAt(1, 2)
        #expect(order(model) == varied)
        model.toggleClubMode(from: .explore, context: context)
        #expect(order(model) == initial)
        #expect(source.subscriptions == 1)
        #expect(source.requests == 3)

        let candidate = MovieSearchMapper.convertToMovie(DataSet.hit(951_001))
        let accepted = try #require(collection.add(candidate, to: .backlog, actionContext: context))
        #expect(accepted.didInsert)
        #expect(accepted.movie.addedAt == DataSet.now)
        try await dataSafetyEventually("The injected queue must provide the backlog patch.") {
            store.backlogMovies.first?.genreIds == [28]
        }
        #expect(source.quick == 1)
        #expect(source.details == 0)
        await model.loadBoundDiscoveryIfNeeded(isSearchFieldFocused: false)
        #expect(order(model) == Array(951_002..<951_014))
        #expect(source.requests == 3)
    }

    @Test func detailFactoryUsesLocalRecommendationsProvidersAndEmptyResult() async throws {
        let files = try resources()
        defer { try? files.dispose() }
        let source = AppShellUITestRecommendations(root: files.rootURL)
        let model = source.makeModel(movies: [], backlog: [])
        let make = try #require(model.dependencies.makeSearchMetadata)
        let first = make()
        _ = await first.loadDetails(for: DataSet.hit(951_001), effectiveRegionCode: "DE")
        #expect(first.recommendations.map(\.id) == [952_001])
        #expect(first.watchProvidersCountry?.flatrate?.first?.provider_id == 910)
        let second = make()
        #expect(first !== second)
        _ = await second.loadDetails(for: DataSet.hit(951_002), effectiveRegionCode: "DE")
        #expect(second.details?.id == 951_002)
        #expect(second.recommendations.isEmpty)
        #expect(source.details == 2)
        #expect(source.requests == 0)
        #expect(source.quick == 0)
    }

    private func order(_ model: MovieSearchViewModel) -> [Int] {
        model.discoveryRows.first { $0.kind == .personalizedRecommendations }?.shelf.results.map(\.id) ?? []
    }

    private func resources() throws -> DataSafetyResources {
        try #require(DataSafetyRuntime.requiresIsolation && !DataSafetyRuntime.allowsLiveServices)
        let files = DataSafetyResources(component: "recommendations-shell")
        files.defaults.set(group, forKey: GroupScopedStorage.UserDefaultsKey.currentGroupId)
        files.defaults.set("DE", forKey: WatchProvidersRegionSettings.storageKey)
        return files
    }

    private func prepare(_ root: URL, _ persistence: PersistenceManager) throws {
        try AppShellUITestCollectionSeed.prepare(root: root, persistence: persistence, groups: [group],
            movies: DataSet.movies, backlog: { _ in [] }, members: AppShellUITestFixture.members)
    }
}
#endif
