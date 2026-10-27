import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct OptionalTailRetryAndJournalTests {
    @Test func temporaryFailureRetriesOnlyAfterFifteenMinutesAndAnotherTrigger() async throws {
        let fixture = try OptionalTailFixture()
        defer { fixture.cleanup() }
        let first = Task { await fixture.store.migrateCastDataIfNeeded() }
        try await dataSafetyEventually("First credits request did not start") { fixture.probe.requests.count == 1 }
        fixture.probe.finish(1, error: URLError(.notConnectedToInternet))
        await first.value
        fixture.probe.instant.addTimeInterval(15 * 60 - 1)
        await fixture.store.migrateCastDataIfNeeded()
        #expect(fixture.probe.requests == [42])
        #expect(fixture.store.movies == [fixture.original])
        fixture.probe.instant.addTimeInterval(1)
        #expect(fixture.probe.requests == [42])
        let retry = Task { await fixture.store.migrateCastDataIfNeeded() }
        try await dataSafetyEventually("A new trigger did not retry after the minimum delay") {
            fixture.probe.requests.count == 2
        }
        fixture.probe.finish(2)
        await retry.value
        #expect(fixture.store.movies.first?.cast?.first?.personId == 100)
    }

    @Test func successfulEmptyCreditsKeepLegacyAndWaitTwentyFourHours() async throws {
        let fixture = try OptionalTailFixture()
        defer { fixture.cleanup() }
        let empty = TMDbCredits(cast: [], crew: [])
        let first = Task { await fixture.store.migrateCastDataIfNeeded() }
        try await dataSafetyEventually("Credits did not start") { fixture.probe.requests.count == 1 }
        fixture.probe.finish(1, credits: empty)
        await first.value
        #expect(fixture.store.movies == [fixture.original])
        fixture.probe.instant.addTimeInterval(24 * 60 * 60 - 1)
        await fixture.store.migrateCastDataIfNeeded()
        #expect(fixture.probe.requests == [42])
        #expect(fixture.store.movies == [fixture.original])
        fixture.probe.instant.addTimeInterval(1)
        let retry = Task { await fixture.store.migrateCastDataIfNeeded() }
        try await dataSafetyEventually("Empty result was not eligible after twenty-four hours") {
            fixture.probe.requests.count == 2
        }
        fixture.probe.finish(2)
        await retry.value
        #expect(fixture.store.movies.first?.cast?.first?.personId == 100)
    }

    @Test func changedSourceIdentityDoesNotInheritTheOldEmptyReceipt() async throws {
        let fixture = try OptionalTailFixture()
        defer { fixture.cleanup() }
        let first = Task { await fixture.store.migrateCastDataIfNeeded() }
        try await dataSafetyEventually("Credits did not start") { fixture.probe.requests.count == 1 }
        fixture.probe.finish(1, credits: TMDbCredits(cast: [], crew: []))
        await first.value
        fixture.store.movies = []
        fixture.store.movies = [fixture.original]
        let reinserted = Task { await fixture.store.migrateCastDataIfNeeded() }
        try await dataSafetyEventually("A reinserted source incorrectly inherited old cooldown evidence") {
            fixture.probe.requests == [42, 42]
        }
        fixture.probe.finish(2)
        await reinserted.value
        #expect(fixture.store.movies.first?.cast?.first?.personId == 100)
    }

    @Test func metadataCannotBypassAJournalWriteFailure() async throws {
        let fixture = try OptionalTailFixture()
        defer { fixture.cleanup() }
        _ = try fixture.journal.recordChanges(saves: [(fixture.original, false)], deleteIDs: [], groupId: "tail-a")
        let originalJournal = try fixture.journal.entriesStrict(groupId: "tail-a")
        let presenceRevision = fixture.store.moviePresenceMergeState.revision
        let task = Task { await fixture.store.migrateCastDataIfNeeded() }
        try await dataSafetyEventually("Credits did not start") { fixture.probe.requests.count == 1 }
        fixture.files.failWrites = true
        fixture.probe.finish(1)
        await task.value
        #expect(fixture.store.movies == [fixture.original])
        #expect(try fixture.journal.entriesStrict(groupId: "tail-a") == originalJournal)
        #expect(try fixture.resources.persistence.loadMoviesStrict(groupId: "tail-a") == [fixture.original])
        #expect(fixture.store.moviePresenceMergeState.revision == presenceRevision)
        #expect(fixture.store.lastCloudSyncError != nil)
    }

    @Test func disabledAutomaticEnrichmentKeepsExplicitLocalOperationAvailable() async throws {
        let fixture = try OptionalTailFixture(automatic: false)
        defer { fixture.cleanup() }
        #expect(await fixture.store.loadFromCloud() == .succeeded)
        #expect(fixture.probe.requests.isEmpty)
        let explicit = Task { await fixture.store.migrateCastDataIfNeeded() }
        try await dataSafetyEventually("Injected explicit enrichment was not available") {
            fixture.probe.requests == [42]
        }
        fixture.probe.finish(1)
        await explicit.value
        #expect(fixture.store.movies.first?.cast?.first?.personId == 100)
    }
}
