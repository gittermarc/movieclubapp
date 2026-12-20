#if targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

/// No initial alignment or discovery is implicit. The test publishes only the values it needs.
@MainActor
struct CollectionExportTestStores {
    let resources: DataSafetyResources
    let movies: MovieStore
    let users: UserStore
    let groups: CloudKitGroupStore

    init(groupID: String? = YearInReviewHistory.group) throws {
        let runtime = DataSafetyRuntime.currentSnapshot
        try #require(runtime.launchDecision.mode == .testing)
        try #require(runtime.requiresIsolation)
        try #require(!runtime.allowsLiveServices)
        let resources = DataSafetyResources(component: "collection-export")
        let defaults = resources.defaults
        defaults.set(groupID, forKey: GroupScopedStorage.UserDefaultsKey.currentGroupId)
        let clock = RatingCoordinatorTestClock()
        clock.now = CollectionExportHistory.now
        let movies = MovieStore(useCloud: false, dependencies: MovieStoreDependencies(
            persistence: resources.persistence, defaults: defaults, ratingTiming: clock,
            networkIsAvailable: { false }, automaticallyStartCloudSync: false,
            automaticallyLoadInitialCloudData: false, quickAddNow: { CollectionExportHistory.now },
            automaticallyEnrichMovieMetadata: false
        ))
        self.resources = resources
        self.movies = movies
        users = UserStore(useCloud: false, persistence: resources.persistence, defaults: defaults,
                          automaticallyLoadInitialCloudData: false, contextProvider: { movies.ratingWriteContext })
        let reader = GroupDiscoveryTestReader()
        if let groupID {
            reader.add(GroupDiscoveryTestFixtures.context(id: groupID))
        }
        groups = CloudKitGroupStore(reader: reader, defaults: defaults, notificationCenter: NotificationCenter())
    }

    func publish(watched: [Movie], backlog: [Movie] = [], members: [User] = CollectionExportHistory.members) {
        users.activate(context: movies.ratingWriteContext)
        movies.isApplyingCloudUpdate = true
        users.isApplyingCloudUpdate = true
        defer {
            movies.isApplyingCloudUpdate = false
            users.isApplyingCloudUpdate = false
        }
        movies.movies = watched
        movies.backlogMovies = backlog
        users.users = members
    }

    func capture() -> Result<CollectionExportSource, CollectionExportFailure> {
        CollectionExportSource.capture(movies: movies, users: users, groups: groups,
                                       expected: movies.ratingWriteContext, memberActivationID: users.groupActivationID)
    }

    var denial: CollectionExportFailure? {
        guard case .failure(let reason) = capture() else { return nil }
        return reason
    }

    func current(_ source: CollectionExportSource) -> Bool {
        source.isCurrent(movies: movies, users: users, groups: groups)
    }

    func validationFailure() async throws -> CollectionExportFailure? {
        let source = try capture().get()
        do {
            _ = try await source.validated()
            return nil
        } catch let reason as CollectionExportFailure {
            return reason
        }
    }
}
#endif
