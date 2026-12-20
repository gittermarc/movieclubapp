#if targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

/// The real stores use a temporary root, a separate defaults suite and
/// the offline rating transport. Only the test can damage or reload files.
@MainActor
struct CollectionExportDurabilitySetup {
    let fixture: MovieRatingIntegrationFixture
    let movies: MovieStore
    let users: UserStore

    init(pendingSync: Bool = false, reusing existing: MovieRatingIntegrationFixture? = nil) throws {
        let runtime = DataSafetyRuntime.currentSnapshot
        try #require(runtime.launchDecision.mode == .testing)
        try #require(runtime.requiresIsolation)
        try #require(!runtime.allowsLiveServices)
        let fixture: MovieRatingIntegrationFixture
        if let existing {
            fixture = existing
        } else {
            fixture = try MovieRatingIntegrationFixture()
        }
        fixture.clock.now = YearInReviewHistory.now
        let movies = fixture.makeStore(useCloud: pendingSync)
        let users = UserStore(
            useCloud: false, persistence: fixture.persistence, defaults: fixture.defaults,
            automaticallyLoadInitialCloudData: false, contextProvider: { movies.ratingWriteContext }
        )
        users.activate(context: movies.ratingWriteContext)
        users.users = [User(id: fixture.reviewerID, name: "Marc")]
        self.fixture = fixture
        self.movies = movies
        self.users = users
    }

    func capture() -> Result<CollectionExportSource, CollectionExportFailure> {
        CollectionExportSource.capture(
            movies: movies, users: users, groups: nil,
            expected: movies.ratingWriteContext, memberActivationID: users.groupActivationID
        )
    }

    var denial: CollectionExportFailure? {
        guard case .failure(let reason) = capture() else { return nil }
        return reason
    }

    func isCurrent(_ source: CollectionExportSource) -> Bool {
        source.isCurrent(movies: movies, users: users, groups: nil)
    }
}
#endif
