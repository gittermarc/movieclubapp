import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct ClubHomeStoreIntegrationTests {
    @Test func boundHomeUsesAcceptedOfflineTextUpsertsAndDeletesButIgnoresDrafts() async throws {
        let fixture = try MovieRatingIntegrationFixture(groupId: "club-home-offline")
        defer { fixture.cleanup() }
        let movies = fixture.makeStore()
        let users = fixture.makeFlowUsers()
        let sources = makeSources(fixture: fixture, movies: movies, users: users)
        await sources.nights.initialLoadTask?.value
        sources.bind(movies: movies, users: users)
        defer { sources.home.stop() }
        try await dataSafetyEventually("The bound Club must initially show the missing contribution.") {
            sources.home.snapshot?.missingRatingCount == 1
        }
        let drafts = fixture.makeFlowDraftStore()
        let session = fixture.makeFlowSession(movieStore: movies, draftStore: drafts)
        await session.activate(movieStore: movies, userStore: users)
        session.editor.editComment("Ein lokal gesicherter, noch nicht abgegebener Entwurf.")
        #expect(await session.close())
        #expect(session.editor.hasDraft)

        sources.home.refresh()
        try await dataSafetyEventually("A draft must leave the Club's missing contribution in place.") {
            sources.home.snapshot?.missingRatingCount == 1 && !sources.home.isBuilding
        }
        #expect(sources.home.snapshot?.missingRatingPreview.map(\.id) == [fixture.movie.id])
        #expect(sources.home.snapshot?.personalRatingsState == .missing)
        #expect(movies.pendingRatingChangesCount == 0)

        let result = await session.save(movieStore: movies, userStore: users)
        #expect(result == .savedPendingSync)
        try await dataSafetyEventually("A locally accepted offline text submission must update the bound Club.") {
            sources.home.snapshot?.missingRatingCount == 0 && !sources.home.isBuilding
        }
        let acceptedMovie = try #require(movies.movies.first { $0.id == fixture.movie.id })
        let accepted = try #require(acceptedMovie.ratings.first { $0.reviewerId == fixture.reviewerID })
        // The editor persists unanswered criteria as zero entries for text-only contributions.
        #expect(accepted.scores.values.allSatisfy { $0 == 0 })
        #expect(accepted.averageScoreNormalizedTo10 == nil)
        #expect(accepted.fazitScore == nil)
        #expect(accepted.comment == "Ein lokal gesicherter, noch nicht abgegebener Entwurf.")
        #expect(movies.pendingRatingChangesCount == 1)
        #expect(sources.home.snapshot?.personalRatingsState == .current)
        #expect(fixture.cloud.sent.isEmpty)

        let deleted = await movies.deleteRating(for: fixture.movie.id, reviewerId: fixture.reviewerID)
        #expect(deleted.isLocallyAccepted)
        try await dataSafetyEventually("A locally accepted offline deletion must restore the Club reminder.") {
            sources.home.snapshot?.missingRatingCount == 1 && !sources.home.isBuilding
        }
        #expect(sources.home.snapshot?.missingRatingPreview.map(\.id) == [fixture.movie.id])
        #expect(sources.home.snapshot?.personalRatingsState == .missing)
        #expect(fixture.cloud.sent.isEmpty)
        #expect(fixture.loader.requestedGroups.isEmpty)
        #expect(sources.goalsCloud.operationCount == 0)
    }

    @Test func readingAndRebuildingSharedHomeAndActivityNeitherWritesNorMarksViewed() async throws {
        let fixture = try MovieRatingIntegrationFixture(groupId: "club-home-read-only")
        defer { fixture.cleanup() }
        let now = Date(timeIntervalSince1970: 1_792_324_800)
        let seeded = (0..<7).map { index in
            Movie(
                title: "Film \(index)", year: "2026",
                addedAt: now.addingTimeInterval(Double(index)), addedByName: "Michi"
            )
        }
        try fixture.persistence.saveMoviesImmediately(seeded, groupId: "club-home-read-only")
        let movies = fixture.makeStore()
        let users = fixture.makeFlowUsers()
        let sources = makeSources(fixture: fixture, movies: movies, users: users)
        await sources.nights.initialLoadTask?.value
        fixture.persistence.flushPendingWritesForTesting()
        let filesBefore = try files(in: fixture.rootURL)
        let defaultsBefore = NSDictionary(dictionary: fixture.defaults.persistentDomain(forName: fixture.defaultsName) ?? [:])
        sources.bind(movies: movies, users: users)
        defer { sources.home.stop() }
        try await dataSafetyEventually("Home and the shared activity feed must both finish their initial projection.") {
            sources.home.snapshot?.activity?.allItems.count == seeded.count && !sources.home.isBuilding
        }
        let context = personalContext(movies: movies, users: users)
        let shared = try #require(sources.activity.snapshot(for: context))
        #expect(shared.items.count == 3)
        #expect(shared.allItems.count == seeded.count)
        #expect(sources.home.snapshot?.activity?.items.map(\.id) == shared.items.map(\.id))
        #expect(sources.home.snapshot?.activity?.allItems.map(\.id) == shared.allItems.map(\.id))
        #expect(sources.home.snapshot?.yearlyGoal.target == 50)
        #expect(sources.home.snapshot?.yearlyGoal.isSuggestedDefault == true)
        let threshold = now.addingTimeInterval(-1)
        #expect(ContentActivityPreviewSnapshotBuilder.newEventsCount(
            in: shared.allItems, currentUserId: users.selectedUser?.id,
            currentUserName: users.selectedUser?.name, unseenThreshold: threshold
        ) == seeded.count)

        sources.home.refresh()
        try await dataSafetyEventually("An explicit projection refresh must settle without domain side effects.") {
            sources.home.snapshot != nil && !sources.home.isBuilding
        }
        #expect(GroupActivitySessionStateStore.lastViewedAt(
            groupId: movies.currentGroupId, userId: users.selectedUser?.id,
            userName: users.selectedUser?.name, defaults: fixture.defaults
        ) == nil)
        #expect(defaultsBefore.isEqual(to: fixture.defaults.persistentDomain(forName: fixture.defaultsName) ?? [:]))
        #expect(try files(in: fixture.rootURL) == filesBefore)
        #expect(fixture.cloud.sent.isEmpty)
        #expect(fixture.loader.requestedGroups.isEmpty)
        #expect(sources.goalsCloud.operationCount == 0)
        #expect(try fixture.pending(movies, groupId: "club-home-read-only").isEmpty)
    }

    @Test func sharedGoalChangesAreObservedAndChangingProfileImmediatelyHidesOldHome() async throws {
        let fixture = try MovieRatingIntegrationFixture(groupId: "club-home-observe")
        defer { fixture.cleanup() }
        let movies = fixture.makeStore()
        let second = User(name: "Michi")
        let users = fixture.makeFlowUsers(additionalMembers: [second])
        let sources = makeSources(fixture: fixture, movies: movies, users: users)
        await sources.nights.initialLoadTask?.value
        sources.bind(movies: movies, users: users)
        defer { sources.home.stop() }
        try await dataSafetyEventually("The original Club profile must project.") {
            sources.home.snapshot?.context.selectedUserID == fixture.reviewerID
        }
        let year = try #require(sources.home.snapshot?.yearlyGoal.year)
        sources.goals.setYearlyTarget(24, selectedYear: year, context: movies.ratingWriteContext)
        try await dataSafetyEventually("The Club must observe the same shared GoalsStore's explicit target.") {
            sources.home.snapshot?.yearlyGoal.target == 24
                && sources.home.snapshot?.yearlyGoal.isSuggestedDefault == false
        }

        users.selectedUser = second
        #expect(sources.home.snapshot == nil)
        #expect(sources.activity.snapshot(for: personalContext(movies: movies, users: users)) == nil)
        try await dataSafetyEventually("The new profile must receive a separately scoped Club snapshot.") {
            sources.home.snapshot?.context.selectedUserID == second.id
                && sources.home.snapshot?.activity != nil
        }
        #expect(fixture.loader.requestedGroups.isEmpty)
        #expect(fixture.cloud.sent.isEmpty)
    }

    @Test func profileRoundtripRetiresOldHomeActionsAndSourceErrorsAreProjected() async throws {
        let fixture = try MovieRatingIntegrationFixture(groupId: "club-home-profile-epoch")
        defer { fixture.cleanup() }
        let movies = fixture.makeStore()
        let second = User(name: "Michi")
        let users = fixture.makeFlowUsers(additionalMembers: [second])
        let sources = makeSources(fixture: fixture, movies: movies, users: users)
        await sources.nights.initialLoadTask?.value
        sources.bind(movies: movies, users: users)
        defer { sources.home.stop() }
        try await dataSafetyEventually("The original Home context must publish.") {
            sources.home.snapshot != nil && !sources.home.isBuilding
        }
        let original = try #require(sources.home.snapshot?.context)
        let firstUser = users.selectedUser
        users.selectedUser = firstUser
        #expect(sources.home.snapshot?.context == original)
        users.selectedUser = second
        users.selectedUser = firstUser
        #expect(sources.home.snapshot == nil)
        #expect(sources.home.contextProvider?() != original)
        #expect(sources.home.contextProvider?().personalRatingContext == original.personalRatingContext)
        try await dataSafetyEventually("A profile roundtrip must publish a fresh personal activation.") {
            sources.home.snapshot?.context.selectedUserID == fixture.reviewerID && !sources.home.isBuilding
        }
        #expect(sources.home.snapshot?.context.personalActivationID != original.personalActivationID)

        movies.lastCloudSyncError = "Simulierter Offlinefehler"
        try await dataSafetyEventually("Sync errors must appear as a readable stale-data state.") {
            sources.home.snapshot?.sourceState.refreshMessage != nil && !sources.home.isBuilding
        }
        #expect(sources.home.snapshot?.sourceState.isCollectionAvailable == true)
        movies.lastCloudSyncError = nil
        try await dataSafetyEventually("A successful refresh must clear the stale-data state.") {
            sources.home.snapshot?.sourceState.refreshMessage == nil && !sources.home.isBuilding
        }
    }

    private func makeSources(
        fixture: MovieRatingIntegrationFixture, movies: MovieStore, users: UserStore
    ) -> ClubHomeIntegrationSources {
        let nights = MovieNightStore(
            useCloud: false,
            persistence: MovieNightLocalPersistence(baseDirectory: fixture.rootURL.appendingPathComponent("nights")),
            defaults: fixture.defaults
        )
        let goalsCloud = ClubHomeGoalsCloudSpy()
        let goals = GoalsStore(userDefaults: fixture.defaults, cloudStore: goalsCloud)
        goals.activate(context: movies.ratingWriteContext)
        return ClubHomeIntegrationSources(
            nights: nights, goals: goals, settings: DisplaySettings(defaults: fixture.defaults),
            activity: ContentActivityPreviewModel(), home: ClubHomeModel(), goalsCloud: goalsCloud
        )
    }

    private func personalContext(movies: MovieStore, users: UserStore) -> ContentPersonalRatingContext {
        ContentPersonalRatingContext(
            groupId: movies.currentGroupId, userGroupId: users.currentGroupId,
            selectedUser: users.selectedUser, members: users.users, writeContext: movies.ratingWriteContext
        )
    }

    private func files(in root: URL) throws -> [String: Data] {
        guard let enumerator = FileManager.default.enumerator(
            at: root, includingPropertiesForKeys: [.isRegularFileKey]
        ) else { return [:] }
        var result: [String: Data] = [:]
        for case let url as URL in enumerator {
            guard try url.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile == true else { continue }
            result[url.path.replacingOccurrences(of: root.path, with: "")] = try Data(contentsOf: url)
        }
        return result
    }
}

@MainActor
private struct ClubHomeIntegrationSources {
    let nights: MovieNightStore
    let goals: GoalsStore
    let settings: DisplaySettings
    let activity: ContentActivityPreviewModel
    let home: ClubHomeModel
    let goalsCloud: ClubHomeGoalsCloudSpy

    func bind(movies: MovieStore, users: UserStore) {
        activity.bind(movieStore: movies, movieNightStore: nights, userStore: users, displaySettings: settings)
        home.bind(
            movieStore: movies, movieNightStore: nights, userStore: users,
            goalsStore: goals, displaySettings: settings, activityModel: activity
        )
    }
}

@MainActor
private final class ClubHomeGoalsCloudSpy: GoalsCloudSyncing {
    private(set) var operationCount = 0
    func fetchGoals(forGroupId groupId: String?) async throws -> [Int: Int] {
        operationCount += 1
        return [:]
    }
    func saveGoal(year: Int, target: Int, groupId: String?) async throws { operationCount += 1 }
    func fetchCustomGoals(forGroupId groupId: String?) async throws -> ViewingCustomGoalsPayload {
        operationCount += 1
        return ViewingCustomGoalsPayload()
    }
    func saveCustomGoals(_ payload: ViewingCustomGoalsPayload, groupId: String?) async throws { operationCount += 1 }
}
