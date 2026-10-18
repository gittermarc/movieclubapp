import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct AppRefreshDraftPersistenceIntegrationTests {
    @Test func offlineStartupAndRecoveryPreserveTheRealOpenDraftLocalFilesAndPendingRating() async throws {
        let context = GroupDiscoveryTestFixtures.context(), center = NotificationCenter()
        let fixture = try MovieRatingIntegrationFixture(groupId: context.id)
        defer { fixture.cleanup() }
        GroupDiscoveryTestFixtures.cache(context, in: fixture.defaults, center: center)
        fixture.defaults.set("Marc", forKey: GroupScopedStorage.UserDefaultsKey.selectedUserName)
        let movies = fixture.makeStore(), memberReader = MemberReadGate()
        let profile = User(id: fixture.reviewerID, name: "Marc")
        let users = UserStore(
            useCloud: false, persistence: fixture.persistence, defaults: fixture.defaults,
            automaticallyLoadInitialCloudData: false, memberReader: memberReader,
            contextProvider: { movies.ratingWriteContext }
        )
        users.users = [profile]
        users.selectedUser = profile
        defer { memberReader.releaseAll() }
        let original = movies.ratingWriteContext
        _ = await movies.upsertRating(for: fixture.movie.id, rating: fixture.rating("Lokal angenommen"))
        movies.ratingSyncCoordinator?.cancelScheduledFlush()
        let pending = try fixture.pending(movies, groupId: context.id)
        #expect(pending.count == 1)
        let session = fixture.makeFlowSession(movieStore: movies, draftStore: fixture.makeFlowDraftStore())
        await session.activate(movieStore: movies, userStore: users)
        let editor = session.editor
        editor.editComment("Noch nicht abgegebener Text")
        #expect(await session.checkpointForNavigation())
        let key = try #require(editor.context?.key)
        let draftURL = GroupScopedStorage.ratingDraftURL(root: fixture.rootURL, key: key)
        let draftBytes = try Data(contentsOf: draftURL)
        let journalURL = fixture.journal.base.journalURL(groupId: context.id)
        let journalBytes = try Data(contentsOf: journalURL)
        let watchedURL = GroupScopedStorage.groupJSONFileURL(
            root: fixture.rootURL, groupId: context.id, fileName: "movies_watched.json"
        )
        let movieBytes = try Data(contentsOf: watchedURL)
        let reader = GroupDiscoveryTestReader()
        reader.add(context)
        reader.accountFailure = GroupDiscoveryTestFixtures.temporary
        let groups = CloudKitGroupStore(reader: reader, defaults: fixture.defaults, notificationCenter: center)
        let completed = TestEventCounter()
        let services = AppRefreshServices(
            currentContext: { movies.ratingWriteContext },
            discover: { await groups.refresh() },
            isDiscoveryCurrent: { groups.isCurrent($0) },
            alignContext: { users.activate(context: $0) },
            flushPending: { writeContext, retryRatings in
                if retryRatings { movies.retryPendingRatings(groupId: writeContext.groupId) }
                movies.flushPendingCloudChanges()
            },
            refreshMovies: { await movies.refreshFromCloudResult(context: $0, force: $1) },
            refreshMembers: { await users.refreshFromCloudResult(context: $0, force: $1) },
            refreshMovieNights: { _, _ in .succeeded },
            refreshGoals: { _ in completed.increment(); return .succeeded },
            invalidateReads: {
                movies.invalidateCloudRefreshRuntime()
                users.invalidateRefreshSession()
            },
            networkIsAvailable: { fixture.network.online },
            sleep: { _ in throw CancellationError() },
            invalidateDiscovery: { groups.invalidateDiscoverySession() }
        )
        let coordinator = AppRefreshCoordinator(services: services, maxAutomaticRetries: 0)
        defer { coordinator.cancelAll() }

        let offline = await coordinator.request(reason: .startup, context: original)
        #expect(!offline.isSuccessful)
        #expect(fixture.loader.requestedGroups.isEmpty)
        #expect(try Data(contentsOf: draftURL) == draftBytes)
        #expect(try Data(contentsOf: journalURL) == journalBytes)
        #expect(try Data(contentsOf: watchedURL) == movieBytes)
        #expect(try fixture.pending(movies, groupId: context.id) == pending)
        #expect(fixture.cloud.sent.isEmpty)

        fixture.loader.holdMovies = true
        fixture.loader.ratingSnapshot = MovieStoreCloudRatingSnapshot(
            ratingsByMovieId: [fixture.movie.id: movies.movies.first?.ratings ?? []],
            deletedKeys: [], isFullSnapshot: true
        )
        reader.accountFailure = nil
        fixture.network.online = true
        coordinator.networkDidChange(isConnected: true)
        try await dataSafetyEventually("The same app run never retried its actual movie read") {
            fixture.loader.requestedGroups.count == 1
        }
        editor.editComment("Neue Eingabe während der Wiederholung")
        fixture.loader.finishMovies(fixture.loader.movieSnapshot)
        try await memberReader.entered.wait()
        memberReader.finish(.success([.init(id: profile.id, name: profile.name)]))
        try await completed.wait()
        await session.activate(movieStore: movies, userStore: users)

        #expect(coordinator.lastResult?.isSuccessful == true)
        #expect(movies.ratingWriteContext == original)
        #expect(users.selectedUser?.id == fixture.reviewerID)
        #expect(fixture.defaults.string(forKey: GroupScopedStorage.UserDefaultsKey.currentGroupId) == context.id)
        #expect(fixture.defaults.string(forKey: GroupScopedStorage.UserDefaultsKey.selectedUserName) == "Marc")
        #expect(session.editor === editor)
        #expect(editor.content.comment == "Neue Eingabe während der Wiederholung")
        #expect(!session.shouldDismiss)
        #expect(movies.movies.first?.ratings.first?.comment == "Lokal angenommen")
        #expect(await session.checkpointForNavigation())
        let restored = try await fixture.makeFlowDraftStore().load(key: key)
        #expect(restored?.content.comment == "Neue Eingabe während der Wiederholung")
    }
}
