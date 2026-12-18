#if targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct YearInReviewStoreSetup {
    let fixture: MovieRatingIntegrationFixture
    let movies: MovieStore
    let users: UserStore
    let calendar: YearInReviewCalendar

    init(pendingSync: Bool = false) throws {
        let runtime = DataSafetyRuntime.currentSnapshot
        try #require(runtime.launchDecision.mode == .testing)
        try #require(runtime.requiresIsolation)
        try #require(!runtime.allowsLiveServices)
        let utc = try #require(TimeZone(secondsFromGMT: 0))
        let fixture = try MovieRatingIntegrationFixture(groupId: "review-a")
        fixture.clock.now = Date(timeIntervalSince1970: 1_790_769_600)
        let movies = fixture.makeStore(useCloud: pendingSync)
        let users = UserStore(useCloud: false, persistence: fixture.persistence, defaults: fixture.defaults,
            automaticallyLoadInitialCloudData: false, contextProvider: { movies.ratingWriteContext })
        users.activate(context: movies.ratingWriteContext)
        users.users = [User(id: fixture.reviewerID, name: "Marc")]
        self.fixture = fixture
        self.movies = movies
        self.users = users
        calendar = YearInReviewCalendar(now: fixture.clock.now, timeZone: utc, locale: Locale(identifier: "de_DE"))
    }

    func capture() -> YearInReviewSource? {
        YearInReviewSource.capture(movies: movies, users: users, expected: movies.ratingWriteContext,
                                   memberActivationID: users.groupActivationID)
    }
}
#endif
