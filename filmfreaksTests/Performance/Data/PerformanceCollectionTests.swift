#if DEBUG
import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct PerformanceCollectionTests {
    @Test(arguments: [100, 1_000, 5_000])
    func recipeKeepsDistinctIDsUnknownDatesAndTextOnlyContributions(count: Int) throws {
        let group = "performance-recipe"
        let split = PerformanceCollection.watchedCount(count)
        let watched = PerformanceCollection.movies(indices: 0..<split, groupID: group, watched: true)
        let backlog = PerformanceCollection.movies(indices: split..<count, groupID: group, watched: false)
        let all = watched + backlog
        let members = PerformanceCollection.members
        let ratings = watched.flatMap(\.ratings)
        let known = watched.filter { $0.watchedDate != nil }
        let knownCast = known.flatMap { $0.cast ?? [] }
        let text = try #require(watched[1].ratings.first)
        let repeatFirst = PerformanceCollection.movies(indices: 0..<10, groupID: group, watched: true)
        #expect(all.count == count && watched.count == count * 8 / 10)
        #expect(known.count == count * 64 / 100)
        #expect(backlog.allSatisfy { $0.watchedDate == nil && $0.ratings.isEmpty })
        let legacy = backlog.filter { $0.cast?.first?.personId == -1 }
        #expect(legacy.count == count / 25)
        #expect(watched.prefix(10).elementsEqual(repeatFirst))
        #expect(all.allSatisfy { $0.groupId == group && $0.genres?.count == 2 && $0.cast?.count == 4 })
        #expect(watched[0].title.count > 70 && watched[0].ratings.isEmpty)
        #expect(Set(all.map(\.id)).count == count)
        #expect(Set(all.compactMap(\.tmdbId)).count == count)
        #expect(Set(knownCast.map(\.personId)).count == 120)
        #expect(Set(all.compactMap(\.posterPath)) == Set(PerformanceCollection.posterPaths))
        #expect(Set(ratings.map(\.id)).count == ratings.count)
        #expect(Set(ratings.compactMap(\.reviewerId)) == Set(members.map(\.id)))
        #expect(ratings.contains { $0.fazitScore != nil && !$0.scores.isEmpty })
        #expect(text.comment?.isEmpty == false)
        #expect(OwnMovieRatingResolver.rating(in: watched[1].ratings, selectedUser: members[1], members: members) == text)
        #expect(RatingCalculation.value(for: text, displayMode: .fazitAverage) == nil)
    }

    @Test func preparedFilesReopenThroughFreshProductionStoresWithoutAnotherSeed() throws {
        let resources = DataSafetyResources(component: "performance-reload")
        defer { try? resources.dispose() }
        let group = "performance-group"
        resources.defaults.set(group, forKey: GroupScopedStorage.UserDefaultsKey.currentGroupId)
        try PerformanceCollection.prepare(count: 100, groupID: group, resources: resources)
        let manifest = PerformanceCollection.manifestURL(resources)
        let data = try Data(contentsOf: manifest)
        let recipe = try JSONDecoder().decode(PerformanceCollection.Manifest.self, from: data)
        #expect(recipe.version == 1 && recipe.total == 100)
        #expect(recipe.watched == 80 && recipe.unknownWatchedDates == 16 && recipe.backlog == 20)
        #expect(recipe.profiles == 6 && recipe.posters == 16)
        let url = resources.persistence.fileURLForTesting(kind: .watchedMovies, groupId: group)
        let sentinel = Date(timeIntervalSince1970: 1_700_000_000)
        try FileManager.default.setAttributes([.modificationDate: sentinel], ofItemAtPath: url.path)
        try PerformanceCollection.prepare(count: 100, groupID: group, resources: resources)
        try PerformanceCollection.validate(count: 100, groupID: group, resources: resources)
        let fresh = PersistenceManager(baseDir: resources.rootURL, userDefaults: resources.defaults)
        let movies = MovieStore(useCloud: false, dependencies: MovieStoreDependencies(
            persistence: fresh, defaults: resources.defaults, networkIsAvailable: { false },
            automaticallyStartCloudSync: false, automaticallyEnrichMovieMetadata: false))
        let users = UserStore(useCloud: false, persistence: fresh, defaults: resources.defaults)
        try PerformanceCollection.validateLoaded(count: 100, groupID: group, movies: movies.movies,
            backlog: movies.backlogMovies, users: users.users)
        #expect(users.selectedUser == PerformanceCollection.members.first)
        #expect(movies.movies == PerformanceCollection.movies(indices: 0..<80, groupID: group, watched: true))
        #expect(movies.backlogMovies == PerformanceCollection.movies(indices: 80..<100, groupID: group, watched: false))
        let attributes = try FileManager.default.attributesOfItem(atPath: url.path)
        #expect(attributes[.modificationDate] as? Date == sentinel)
        let unchanged = try Data(contentsOf: manifest)
        #expect(unchanged == data)
    }
}
#endif
