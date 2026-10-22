import Foundation
import Testing
@testable import filmfreaks

@MainActor
final class ClubHomeFocusStoreFixture {
    let resources = DataSafetyResources(component: "club-night-focus")
    let data = ClubHomeTestFixture()
    let clock = ClubHomeFocusTestClock()
    let boundary = ClubHomeFocusBoundaryGate()
    let movieLoader = MovieRatingIntegrationCloudLoader()
    let ratingTransport = RatingCoordinatorTestTransport()
    let goalsCloud = ClubHomeFocusGoalsCloud()
    let movies: MovieStore
    let users: UserStore
    let nights: MovieNightStore
    let goals: GoalsStore
    let settings: DisplaySettings
    let activity = ContentActivityPreviewModel()
    let home: ClubHomeModel
    let start: Date
    let end: Date
    let eventID: UUID
    let futureID: UUID

    init() throws {
        start = data.date(year: 2026, month: 10, day: 18, hour: 23).addingTimeInterval(1_800)
        end = start.addingTimeInterval(6 * 3_600)
        eventID = data.uuid(201)
        futureID = data.uuid(202)
        clock.now = start.addingTimeInterval(-1)
        resources.defaults.set("club-a", forKey: GroupScopedStorage.UserDefaultsKey.currentGroupId)
        for group in ["club-a", "club-b"] {
            try resources.persistence.saveMoviesImmediately([data.movie(1)], groupId: group)
            try resources.persistence.saveBacklogMoviesImmediately([], groupId: group)
            resources.persistence.saveUsers([data.member, User(id: data.uuid(90), name: data.member.name)], groupId: group)
        }
        resources.persistence.flushPendingWritesForTesting()
        movies = MovieStore(useCloud: false, dependencies: MovieStoreDependencies(
            persistence: resources.persistence, defaults: resources.defaults,
            ratingTransport: ratingTransport, cloudLoader: movieLoader, networkIsAvailable: { false },
            automaticallyStartCloudSync: false, automaticallyLoadInitialCloudData: false))
        users = UserStore(useCloud: false, persistence: resources.persistence, defaults: resources.defaults)
        users.selectedUser = data.member
        nights = MovieNightStore(useCloud: false,
            persistence: MovieNightLocalPersistence(baseDirectory: resources.rootURL.appendingPathComponent("nights")),
            defaults: resources.defaults)
        goals = GoalsStore(userDefaults: resources.defaults, cloudStore: goalsCloud)
        goals.activate(context: movies.ratingWriteContext)
        settings = DisplaySettings(defaults: resources.defaults)
        let clock = self.clock
        let boundary = self.boundary
        home = ClubHomeModel(now: { clock.now }, calendar: { clock.calendar }, timeZone: { clock.timeZone },
            sleep: { try await boundary.wait($0) })
    }

    func prepare() async throws {
        await nights.initialLoadTask?.value
        for group in ["club-a", "club-b"] {
            nights.eventsByGroup[group] = [
                MovieNightEvent(id: eventID, groupId: group, proposedStart: start,
                    proposerUserId: data.member.id, proposerName: data.member.name, status: .scheduled),
                MovieNightEvent(id: futureID, groupId: group,
                    proposedStart: data.date(year: 2026, month: 10, day: 19, hour: 12),
                    proposerUserId: data.member.id, proposerName: data.member.name)
            ]
        }
        activity.bind(movieStore: movies, movieNightStore: nights, userStore: users, displaySettings: settings)
        try await dataSafetyEventually("Die gemeinsame Aktivitätsquelle muss vor dem Home-Binding bereit sein.") {
            self.activity.revision > 0 && !self.activity.isBuilding
        }
        home.bind(movieStore: movies, movieNightStore: nights, userStore: users, goalsStore: goals,
            displaySettings: settings, activityModel: activity)
        try await settled()
    }

    func settled() async throws {
        try await dataSafetyEventually("Die isolierte Home-Projektion und ihre Einmalgrenze müssen bereit sein.") {
            self.home.snapshot?.generatedAt == self.clock.now && !self.home.isBuilding && self.boundary.pendingCount == 1
        }
    }

    func cleanup() {
        home.stop()
        boundary.cancelAll()
        try? resources.dispose()
    }
}

@MainActor
final class ClubHomeFocusTestClock {
    var now = Date(timeIntervalSince1970: 0)
    var calendar = Calendar(identifier: .gregorian)
    var timeZone = TimeZone(secondsFromGMT: 0)!
}

@MainActor
final class ClubHomeFocusGoalsCloud: GoalsCloudSyncing {
    private(set) var calls = 0
    func fetchGoals(forGroupId groupId: String?) async throws -> [Int: Int] { calls += 1; return [:] }
    func saveGoal(year: Int, target: Int, groupId: String?) async throws { calls += 1 }
    func fetchCustomGoals(forGroupId groupId: String?) async throws -> ViewingCustomGoalsPayload {
        calls += 1
        return ViewingCustomGoalsPayload()
    }
    func saveCustomGoals(_ payload: ViewingCustomGoalsPayload, groupId: String?) async throws { calls += 1 }
}
