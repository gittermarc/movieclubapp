import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct OptionalTailRefreshTests {
    @Test func initAndSuccessfulRefreshShareTheSameHeldOptionalCredits() async throws {
        let fixture = try OptionalTailFixture(automatic: true)
        defer { fixture.cleanup() }
        try await dataSafetyEventually("Init did not schedule optional credits") { fixture.probe.requests == [42] }
        #expect(await fixture.store.refreshFromCloudResult(context: fixture.store.ratingWriteContext) == .succeeded)
        #expect(fixture.loader.commits == 1)
        #expect(!fixture.store.isRefreshingFromCloud)
        #expect(fixture.probe.requests == [42])
        fixture.probe.finish(1)
        await fixture.store.castMetadataEnrichment.waitForCurrentRun()
        #expect(fixture.probe.requests == [42])
        #expect(fixture.store.movies.first?.cast?.first?.personId == 100)
    }

    @Test func successfulRequiredReadAndBothWaiterKindsEndWhileCreditsRemainHeld() async throws {
        let fixture = try OptionalTailFixture(eligibleAtInit: false, automatic: true)
        defer { fixture.cleanup() }
        var cloudMovie = fixture.original
        cloudMovie.tmdbId = 42
        fixture.loader.movie = cloudMovie
        fixture.loader.holdMovies = true
        let context = fixture.store.ratingWriteContext
        var ownerResult: DomainRefreshResult?
        var joinedResult: DomainRefreshResult?
        var receiptResult: Bool?
        let owner = Task { ownerResult = await fixture.store.loadFromCloud() }
        try await dataSafetyEventually("Required movie read did not start") { fixture.loader.movieReads == 1 }
        let entered = TestEventCounter()
        let joined = Task {
            entered.increment()
            joinedResult = await fixture.store.refreshFromCloudResult(context: context)
        }
        let receipt = Task {
            entered.increment()
            receiptResult = await fixture.store.cloudRefreshCompletion.wait()
        }
        try await entered.wait(for: 2)
        fixture.loader.finishMovies()
        try await dataSafetyEventually("Optional credits were not scheduled") { fixture.probe.requests == [42] }
        try await dataSafetyEventually("The required completion waited for optional credits") {
            ownerResult != nil && joinedResult != nil && receiptResult != nil
        }
        #expect(ownerResult == .succeeded)
        #expect(joinedResult == .succeeded)
        #expect(receiptResult == true)
        #expect(fixture.loader.movieReads == 1 && fixture.loader.ratingReads == 1)
        #expect(fixture.loader.commits == 1)
        #expect(!fixture.store.isRefreshingFromCloud && !fixture.store.isSyncing)
        #expect(fixture.store.movies.first?.cast == fixture.original.cast)
        #expect(try fixture.resources.persistence.loadMoviesStrict(groupId: "tail-a") == [cloudMovie])
        fixture.probe.finish(1)
        await fixture.store.castMetadataEnrichment.waitForCurrentRun()
        await owner.value
        await joined.value
        await receipt.value
        #expect(fixture.store.movies.first?.cast?.first?.personId == 100)
    }

    @Test func failedRatingsReadCannotBecomeSuccessOrStartOptionalCredits() async throws {
        let fixture = try OptionalTailFixture(eligibleAtInit: false, automatic: true)
        defer { fixture.cleanup() }
        var cloudMovie = fixture.original
        cloudMovie.tmdbId = 42
        fixture.loader.movie = cloudMovie
        fixture.loader.ratingsError = URLError(.notConnectedToInternet)
        let result = await fixture.store.refreshFromCloudResult(context: fixture.store.ratingWriteContext)
        if case .failed = result {} else { Issue.record("A failed required ratings read must remain failed") }
        #expect(fixture.loader.commits == 0)
        #expect(fixture.probe.requests.isEmpty)
        #expect(fixture.store.movies == [fixture.original])
        #expect(!fixture.store.isRefreshingFromCloud)
    }

    @Test func aNewSessionStartsBeforeOldCreditsFinishAndOldCompletionCannotClearIt() async throws {
        let fixture = try OptionalTailFixture()
        defer { fixture.cleanup() }
        let old = Task { await fixture.store.migrateCastDataIfNeeded() }
        try await dataSafetyEventually("Old credits did not start") { fixture.probe.requests == [42] }
        fixture.store.invalidateCloudRefreshRuntime()
        var next = fixture.original
        next.tmdbId = 99
        fixture.store.movies = [next]
        var newFinished = false
        let newer = Task {
            await fixture.store.migrateCastDataIfNeeded()
            newFinished = true
        }
        try await dataSafetyEventually("New activation was blocked by the old migration") {
            fixture.probe.requests == [42, 99]
        }
        fixture.probe.finish(1)
        await old.value
        #expect(!newFinished)
        #expect(fixture.store.movies == [next])
        let duplicate = Task { await fixture.store.migrateCastDataIfNeeded() }
        fixture.probe.finish(2)
        await newer.value
        await duplicate.value
        #expect(fixture.probe.requests == [42, 99])
        #expect(fixture.store.movies.first?.tmdbId == 99)
        #expect(fixture.store.movies.first?.cast?.first?.personId == 100)
    }
}
