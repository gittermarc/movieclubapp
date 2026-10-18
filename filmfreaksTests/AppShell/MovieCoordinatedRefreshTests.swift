import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieCoordinatedRefreshTests {
    @Test func matchingSuccessfulOrdinaryPassIsJoinedWithoutASecondRead() async throws {
        let fixture = try CoordinatedMovieRefreshFixture()
        defer { fixture.cleanup() }
        fixture.loader.heldRequests = [1]
        let early = Task { await fixture.store.loadFromCloud() }
        try await dataSafetyEventually("Early movie read did not start") { fixture.loader.groups.count == 1 }
        let entered = TestEventCounter()
        var returned = false
        let joined = Task {
            entered.increment()
            let result = await fixture.store.refreshFromCloudResult(context: fixture.store.ratingWriteContext)
            returned = true
            return result
        }
        try await entered.wait()
        #expect(!returned)
        fixture.loader.finish(1)
        #expect(await early.value == .succeeded)
        #expect(await joined.value == .succeeded)
        #expect(fixture.loader.groups.count == 1)
        #expect(fixture.loader.maximumActiveRequests == 1)
    }

    @Test func failedEarlyReadHasOneSharedAwaitedSuccessorForConcurrentConsumers() async throws {
        let fixture = try CoordinatedMovieRefreshFixture()
        defer { fixture.cleanup() }
        fixture.loader.heldRequests = [1, 2]
        let early = Task { await fixture.store.loadFromCloud() }
        try await dataSafetyEventually("Early read did not start") { fixture.loader.groups.count == 1 }
        let context = fixture.store.ratingWriteContext
        let entered = TestEventCounter()
        var finished = 0
        let first = Task {
            entered.increment()
            let result = await fixture.store.refreshFromCloudResult(context: context)
            finished += 1
            return result
        }
        let second = Task {
            entered.increment()
            let result = await fixture.store.refreshFromCloudResult(context: context)
            finished += 1
            return result
        }
        try await entered.wait(for: 2)
        fixture.loader.finish(1, error: URLError(.notConnectedToInternet))
        _ = await early.value
        try await dataSafetyEventually("Required successor did not start") { fixture.loader.groups.count == 2 }
        #expect(finished == 0)
        fixture.loader.finish(2)
        #expect(await first.value == .succeeded)
        #expect(await second.value == .succeeded)
        #expect(fixture.loader.groups.count == 2)
        #expect(fixture.loader.maximumActiveRequests == 1)
    }

    @Test func coordinatedFailureIsReturnedWithoutPretendingCompletionOrImplicitRetry() async throws {
        let fixture = try CoordinatedMovieRefreshFixture()
        defer { fixture.cleanup() }
        fixture.loader.heldRequests = [1]
        let context = fixture.store.ratingWriteContext
        let first = Task { await fixture.store.refreshFromCloudResult(context: context) }
        try await dataSafetyEventually("Coordinated read did not start") { fixture.loader.groups.count == 1 }
        let entered = TestEventCounter()
        let second = Task {
            entered.increment()
            return await fixture.store.refreshFromCloudResult(context: context)
        }
        try await entered.wait()
        fixture.loader.finish(1, error: URLError(.notConnectedToInternet))
        let failed = await first.value
        #expect(await second.value == failed)
        if case .failed(let message, _) = failed { #expect(!message.isEmpty) }
        else { Issue.record("A failed live read must not report success") }
        #expect(fixture.loader.groups.count == 1)
        #expect(fixture.store.lastRefreshAt == nil)
        #expect(fixture.store.movies.map(\.id) == [fixture.movie.id])
        #expect(await fixture.store.refreshFromCloudResult(context: context, force: false) == .succeeded)
        #expect(fixture.loader.groups.count == 2)
    }

    @Test func newlyAvailableRoutingRequiresOneFreshSharedPassAfterTheEarlyRead() async throws {
        let fixture = try CoordinatedMovieRefreshFixture()
        defer { fixture.cleanup() }
        fixture.loader.heldRequests = [1, 2]
        let early = Task { await fixture.store.loadFromCloud() }
        try await dataSafetyEventually("Early read did not start") { fixture.loader.groups.count == 1 }
        let entered = TestEventCounter()
        var returned = false
        let waiting = Task {
            entered.increment()
            let result = await fixture.store.refreshFromCloudResult(context: fixture.store.ratingWriteContext)
            returned = true
            return result
        }
        try await entered.wait()
        GroupContextStore.upsert(GroupContext(
            id: "coordinated-a", name: "A", scope: .private,
            zoneName: "group.coordinated-a", ownerName: "owner"
        ), defaults: fixture.resources.defaults, notificationCenter: NotificationCenter())
        fixture.loader.finish(1)
        #expect(await early.value == .superseded)
        try await dataSafetyEventually("Fresh routing pass did not start") { fixture.loader.groups.count == 2 }
        #expect(!returned)
        fixture.loader.finish(2)
        #expect(await waiting.value == .succeeded)
        #expect(fixture.loader.maximumActiveRequests == 1)
    }

    @Test(arguments: [false, true])
    func activationGenerationRejectsLateSuccessAndLateFailureAfterAToBToA(fail: Bool) async throws {
        let fixture = try CoordinatedMovieRefreshFixture()
        defer { fixture.cleanup() }
        fixture.loader.heldRequests = [1]
        let context = fixture.store.ratingWriteContext
        let first = Task { await fixture.store.refreshFromCloudResult(context: context) }
        try await dataSafetyEventually("Read did not start") { fixture.loader.groups.count == 1 }
        fixture.store.activateGroup(id: "coordinated-b", name: "B", refresh: false)
        fixture.store.activateGroup(id: "coordinated-a", name: "A", refresh: false)
        fixture.loader.snapshot = MovieStoreCloudMovieSnapshot(entries: [], deletedMovieIDs: [], isFullSnapshot: true)
        fixture.loader.finish(1, error: fail ? URLError(.notConnectedToInternet) : nil)
        #expect(await first.value == .superseded)
        #expect(fixture.store.ratingWriteContext != context)
        #expect(fixture.store.movies.map(\.id) == [fixture.movie.id])
        #expect(fixture.store.lastCloudSyncError == nil)
        #expect(fixture.store.lastRefreshAt == nil)
    }

    @Test(arguments: [false, true])
    func accountRuntimeRejectsLateResultWithoutChangingEditorActivation(fail: Bool) async throws {
        let fixture = try CoordinatedMovieRefreshFixture()
        defer { fixture.cleanup() }
        fixture.loader.heldRequests = [1]
        let context = fixture.store.ratingWriteContext
        let first = Task { await fixture.store.refreshFromCloudResult(context: context) }
        try await dataSafetyEventually("Read did not start") { fixture.loader.groups.count == 1 }
        fixture.store.invalidateCloudRefreshRuntime()
        fixture.loader.snapshot = MovieStoreCloudMovieSnapshot(entries: [], deletedMovieIDs: [], isFullSnapshot: true)
        fixture.loader.finish(1, error: fail ? URLError(.notConnectedToInternet) : nil)
        #expect(await first.value == .superseded)
        #expect(fixture.store.ratingWriteContext == context)
        #expect(fixture.store.movies.map(\.id) == [fixture.movie.id])
        #expect(fixture.store.lastCloudSyncError == nil)
        #expect(fixture.store.lastRefreshAt == nil)
    }

    @Test func cancellingAJoiningConsumerDoesNotCancelTheOwnedRead() async throws {
        let fixture = try CoordinatedMovieRefreshFixture()
        defer { fixture.cleanup() }
        fixture.loader.heldRequests = [1]
        let context = fixture.store.ratingWriteContext
        let owner = Task { await fixture.store.refreshFromCloudResult(context: context) }
        try await dataSafetyEventually("Read did not start") { fixture.loader.groups.count == 1 }
        let entered = TestEventCounter()
        let joiner = Task {
            entered.increment()
            return await fixture.store.refreshFromCloudResult(context: context)
        }
        try await entered.wait()
        joiner.cancel()
        #expect(await joiner.value == .superseded)
        #expect(fixture.store.isRefreshingFromCloud)
        fixture.loader.finish(1)
        #expect(await owner.value == .succeeded)
        #expect(fixture.loader.groups.count == 1)
    }

    @Test func disablingAutomaticInitialReadPreservesRatingWriterAndDurableOutboxRestoration() throws {
        let fixture = try MovieRatingIntegrationFixture(groupId: "writer-preserved")
        defer { fixture.cleanup() }
        let dependencies = MovieStoreDependencies(
            persistence: fixture.persistence, defaults: fixture.defaults, ratingJournal: fixture.journal,
            ratingTransport: fixture.cloud, ratingTiming: fixture.clock, cloudLoader: fixture.loader,
            networkIsAvailable: { false }, automaticallyStartCloudSync: false,
            automaticallyLoadInitialCloudData: false
        )
        let store = MovieStore(useCloud: true, dependencies: dependencies)
        defer { store.ratingSyncCoordinator?.cancelScheduledFlush() }
        #expect(!store.automaticallyLoadInitialCloudData)
        #expect(store.ratingSyncCoordinator != nil)
        #expect(store.restoredRatingGroups.contains("writer-preserved"))
        #expect(fixture.loader.requestedGroups.isEmpty)
        #expect(store.movies.map(\.id) == [fixture.movie.id])
    }
}
