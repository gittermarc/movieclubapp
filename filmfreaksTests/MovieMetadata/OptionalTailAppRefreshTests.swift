import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct OptionalTailAppRefreshTests {
    @Test func appCompletionAndMatchingWaiterFinishWhileActualOptionalCreditsRemainHeld() async throws {
        let fixture = try OptionalTailFixture(eligibleAtInit: false, automatic: true)
        let reader = GroupDiscoveryTestReader()
        let notifications = NotificationCenter()
        let group = GroupDiscoveryTestFixtures.context(id: "tail-a", name: "Optional tail")
        reader.add(group)
        GroupDiscoveryTestFixtures.cache(group, in: fixture.resources.defaults, center: notifications)
        let groups = CloudKitGroupStore(reader: reader, defaults: fixture.resources.defaults,
                                       notificationCenter: notifications)
        let goalsGate = SnapshotBuildTestGate()
        let store = fixture.store
        var movie = fixture.original
        movie.tmdbId = 42
        fixture.loader.movie = movie
        fixture.loader.holdMovies = true
        let context = store.ratingWriteContext
        var remainingReads: [AppRefreshDomain] = []
        let services = AppRefreshServices(
            currentContext: { store.ratingWriteContext },
            discover: { await groups.refresh() },
            isDiscoveryCurrent: { groups.isCurrent($0) },
            alignContext: { _ in },
            flushPending: { _, _ in store.flushPendingCloudChanges() },
            refreshMovies: { context, force in
                await store.refreshFromCloudResult(context: context, force: force)
            },
            refreshMembers: { _, _ in remainingReads.append(.members); return .succeeded },
            refreshMovieNights: { _, _ in remainingReads.append(.movieNights); return .succeeded },
            refreshGoals: { _ in
                remainingReads.append(.goals)
                await goalsGate.wait()
                return .succeeded
            },
            invalidateReads: { store.invalidateCloudRefreshRuntime() },
            networkIsAvailable: { true },
            sleep: { _ in throw CancellationError() },
            invalidateDiscovery: { groups.invalidateDiscoverySession() }
        )
        let coordinator = AppRefreshCoordinator(services: services, maxAutomaticRetries: 0)
        var delivered: [AppRefreshResult] = []
        var requiredReadWasFinishedAtDelivery: [Bool] = []
        var creditsWereHeldAtDelivery: [Bool] = []
        coordinator.didComplete = { result in
            delivered.append(result)
            requiredReadWasFinishedAtDelivery.append(
                !store.isRefreshingFromCloud && fixture.loader.commits == 1
            )
            creditsWereHeldAtDelivery.append(
                fixture.probe.requests == [42] && store.movies.first?.cast == fixture.original.cast
            )
        }
        defer {
            goalsGate.release()
            coordinator.cancelAll()
            fixture.cleanup()
        }
        var result: AppRefreshResult?
        var joinedResult: AppRefreshResult?
        let required = Task { result = await coordinator.request(reason: .startup, context: context) }
        var joined: Task<Void, Never>?
        do {
            try await dataSafetyEventually("The actual required movie read did not begin") {
                fixture.loader.movieReads == 1
            }
            fixture.loader.finishMovies()
            try await dataSafetyEventually("Optional credits or the last required domain did not begin") {
                fixture.probe.requests == [42] && goalsGate.isHolding
            }
            #expect(fixture.loader.movieReads == 1 && fixture.loader.ratingReads == 1)
            #expect(fixture.loader.commits == 1)
            #expect(!store.isRefreshingFromCloud)
            #expect(result == nil && delivered.isEmpty)
            #expect(try fixture.resources.persistence.loadMoviesStrict(groupId: "tail-a") == [movie])

            let entered = TestEventCounter()
            joined = Task {
                entered.increment()
                joinedResult = await coordinator.request(reason: .startup, context: context)
            }
            try await entered.wait(for: 1)
            goalsGate.release()
            try await dataSafetyEventually("App completion waited for optional credits") {
                result != nil && joinedResult != nil && delivered.count == 1
            }
            await required.value
            await joined?.value
            let completed = try #require(result)
            #expect(completed.status == .succeeded && completed.isSuccessful)
            #expect(completed.context == context && completed.domains.count == 4)
            #expect(completed.domains.values.allSatisfy { $0 == .succeeded })
            #expect(joinedResult == completed)
            #expect(delivered == [completed] && coordinator.lastResult == completed)
            #expect(requiredReadWasFinishedAtDelivery == [true])
            #expect(creditsWereHeldAtDelivery == [true])
            #expect(remainingReads == [.members, .movieNights, .goals])
            #expect(fixture.loader.movieReads == 1 && fixture.loader.ratingReads == 1)
            #expect(!store.isRefreshingFromCloud && !store.isSyncing && !coordinator.isRefreshing)
            #expect(store.movies.first?.cast == fixture.original.cast)
            #expect(fixture.probe.requests == [42])
        } catch {
            goalsGate.release()
            coordinator.cancelAll()
            fixture.loader.cancelPending()
            fixture.probe.releaseAll()
            await required.value
            await joined?.value
            await store.castMetadataEnrichment.waitForCurrentRun()
            throw error
        }
        fixture.probe.finish(1)
        await store.castMetadataEnrichment.waitForCurrentRun()
        #expect(store.movies.first?.cast?.first?.personId == 100)
        #expect(delivered.count == 1)
    }
}
