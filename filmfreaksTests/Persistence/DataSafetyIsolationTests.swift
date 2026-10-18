import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct DataSafetyIsolationTests {
    @Test func actualHostedTestProcessWasIsolatedBeforeAppBootstrap() {
        let snapshot = DataSafetyRuntime.prepareForAppBootstrap()
        // Check the initial process decision, not only a decision made after this
        // test bundle has loaded. A late-only safeguard cannot satisfy this test.
        #expect(snapshot.launchDecision.mode != .application)
        #expect(snapshot.effectiveDecision.mode != .application)
        #expect(DataSafetyRuntime.requiresIsolation)
        #expect(!DataSafetyRuntime.allowsLiveServices)
        #expect(FilmfreaksAppState().live == nil)
        #expect(FilmfreaksLiveAppEnvironment() == nil)
    }

    @Test func actualHostedTestPreferencesAndDefaultPathsStayInsideTheIsolatedProcess() throws {
        let first = DataSafetyRuntime.currentSnapshot
        let suiteName = try #require(first.defaultsSuiteName)
        #expect(suiteName.hasPrefix("filmfreaks.isolated.process."))
        #expect(first.storageScope == .isolatedProcess)
        let defaults = DataSafetyRuntime.defaults
        #expect(defaults === DataSafetyRuntime.defaults)
        let root = GroupScopedStorage.applicationSupportRootURL()
        #expect(root.path.hasPrefix(DataSafetyRuntime.processRoot.path + "/"))
        #expect(DataSafetyRuntime.currentSnapshot == first)
        #expect(GroupScopedStorage.applicationSupportRootURL() == root)
    }

    @Test func omittedDependenciesAndPreviewsHaveIndependentFilesAndPreferences() throws {
        let first = MovieStoreDependencies()
        let second = MovieStoreDependencies()
        #expect(first.persistence.rootURL != second.persistence.rootURL)
        first.defaults.set("only-first", forKey: GroupScopedStorage.UserDefaultsKey.currentGroupId)
        #expect(second.defaults.string(forKey: GroupScopedStorage.UserDefaultsKey.currentGroupId) == nil)
        #expect(!first.automaticallyStartCloudSync)
        #expect(!first.networkIsAvailable())

        let night = MovieNightStore()
        let members = UserStore()
        #expect(!night.useCloud)
        #expect(night.cloudStore == nil)
        #expect(!members.useCloud)
        #expect(!MovieNightStore.preview().useCloud)
        #expect(!UserStore.preview().useCloud)
    }

    @Test func arrivalAndRouletteMutationsLeaveForeignCachesAndPreferencesByteIdentical() async throws {
        let foreign = DataSafetyResources(component: "foreign-sentinel")
        defer { try? foreign.dispose() }
        let group = "synthetic-foreign-group"
        foreign.defaults.set(group, forKey: GroupScopedStorage.UserDefaultsKey.currentGroupId)
        foreign.defaults.set("keep-preference", forKey: "sentinel")
        let rating = Rating(reviewerName: "Synthetic member", scores: [.action: 2], comment: "Keep review")
        let existing = Movie(title: "Keep watched", year: "2000", ratings: [rating])
        try foreign.persistence.saveMoviesImmediately([existing], groupId: group)
        try foreign.persistence.saveBacklogMoviesImmediately([Movie(title: "Keep backlog", year: "2001")], groupId: group)
        foreign.persistence.saveUsers([User(name: "Keep member")], groupId: group)
        foreign.persistence.flushPendingWritesForTesting()
        let urls = [PersistenceManager.Kind.watchedMovies, .backlogMovies, .users].map {
            foreign.persistence.fileURLForTesting(kind: $0, groupId: group)
        }
        let before = try urls.map { try Data(contentsOf: $0) }
        // Compare every value owned by this suite. The merged lookup dictionary
        // also includes system/registration defaults populated by parallel tests.
        let preferencesBefore = try #require(foreign.defaults.persistentDomain(forName: foreign.suiteName))
        #expect(preferencesBefore[GroupScopedStorage.UserDefaultsKey.currentGroupId] as? String == group)
        #expect(preferencesBefore["sentinel"] as? String == "keep-preference")
        let nightPersistence = MovieNightLocalPersistence(baseDirectory: foreign.rootURL)
        await nightPersistence.save(.empty())
        let nightURL = await nightPersistence.fileURLForTesting()
        let nightBefore = try Data(contentsOf: nightURL)

        try await withIsolatedMovieStore { store in
            store.movies = []
            store.backlogMovies = [Movie(title: "Arrival", year: "2016")]
        }
        try await withIsolatedMovieNightStore { store in
            await store.initialLoadTask?.value
            _ = store.saveRoulettePreset(
                groupId: "synthetic-preset-group", name: "Sci-Fi",
                movieRefs: [MovieNightMovieRef(movieId: UUID(), title: "Arrival", year: "2016", posterPath: nil, tmdbId: nil)]
            )
        }
        #expect(try urls.map { try Data(contentsOf: $0) } == before)
        #expect(try Data(contentsOf: nightURL) == nightBefore)
        let preferencesAfter = try #require(foreign.defaults.persistentDomain(forName: foreign.suiteName))
        #expect((preferencesAfter as NSDictionary).isEqual(preferencesBefore as NSDictionary))
    }

    @Test func restartWithSameIsolatedPersistenceRetainsMoviesRatingsAndMembers() throws {
        let resources = DataSafetyResources(component: "restart-test")
        defer { try? resources.dispose() }
        let group = "synthetic-restart-group"
        resources.defaults.set(group, forKey: GroupScopedStorage.UserDefaultsKey.currentGroupId)
        let dependencies = MovieStoreDependencies(
            persistence: resources.persistence, defaults: resources.defaults,
            networkIsAvailable: { false }, automaticallyStartCloudSync: false
        )
        let first = MovieStore(useCloud: false, dependencies: dependencies)
        let rating = Rating(reviewerName: "Synthetic member", scores: [.action: 3], comment: "Retained")
        let movie = Movie(title: "Retained movie", year: "2000", ratings: [rating])
        first.movies = [movie]
        first.backlogMovies = [Movie(title: "Retained backlog", year: "2001")]
        let members = UserStore(useCloud: false, persistence: resources.persistence, defaults: resources.defaults)
        members.users = [User(name: "Retained member")]
        resources.persistence.flushPendingWritesForTesting()

        let restarted = MovieStore(useCloud: false, dependencies: dependencies)
        let restartedMembers = UserStore(useCloud: false, persistence: resources.persistence, defaults: resources.defaults)
        #expect(restarted.movies.map(\.id) == [movie.id])
        #expect(restarted.movies.first?.ratings.first?.comment == "Retained")
        #expect(restarted.backlogMovies.first?.title == "Retained backlog")
        #expect(restartedMembers.users.first?.name == "Retained member")
    }
}
