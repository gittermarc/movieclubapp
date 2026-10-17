import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieRatingDurabilityIntegrationTests {
    @Test func offlineSaveRestoresAfterRestartAndAcknowledgementSurvivesOfflineRestart() async throws {
        let fixture = try MovieRatingIntegrationFixture()
        defer { fixture.cleanup() }
        let first = fixture.makeStore()

        let result = await first.upsertRating(for: fixture.movie.id, rating: fixture.rating("Offline gespeichert"))

        #expect(result == .savedPendingSync)
        #expect(fixture.comment(in: first) == "Offline gespeichert")
        #expect(fixture.cloud.sent.isEmpty)
        #expect(first.pendingRatingChangesCount == 1)
        let durablePending = try fixture.journal.entries(groupId: nil)
        #expect(durablePending.count == 1)
        first.ratingSyncCoordinator?.cancelScheduledFlush()

        let restarted = fixture.makeStore()
        #expect(fixture.comment(in: restarted) == "Offline gespeichert")
        #expect(restarted.pendingRatingChangesCount == 1)
        fixture.network.online = true
        try await fixture.flush(restarted)
        #expect(restarted.pendingRatingChangesCount == 0)
        let remaining = try fixture.journal.entries(groupId: nil)
        #expect(remaining.isEmpty)

        fixture.network.online = false
        let confirmedRestart = fixture.makeStore()
        #expect(fixture.comment(in: confirmedRestart) == "Offline gespeichert")
        #expect(confirmedRestart.pendingRatingChangesCount == 0)
        #expect(fixture.cloud.sent.count == 1)
    }

    @Test func localOnlySaveIsDurableAndNeverQueuesCloudWork() async throws {
        let fixture = try MovieRatingIntegrationFixture()
        defer { fixture.cleanup() }
        let store = fixture.makeStore(useCloud: false)

        let result = await store.upsertRating(for: fixture.movie.id, rating: fixture.rating("Nur lokal"))

        #expect(result == .saved)
        #expect(fixture.comment(in: fixture.makeStore(useCloud: false)) == "Nur lokal")
        #expect(store.pendingCloudChangesCount == 0)
        #expect(store.ratingSyncCoordinator == nil)
        #expect(fixture.cloud.sent.isEmpty)
    }

    @Test func failedBaselineWriteDoesNotAcceptOrChangeTheDraft() async throws {
        let fixture = try MovieRatingIntegrationFixture()
        defer { fixture.cleanup() }
        let store = fixture.makeStore()
        fixture.fileAccess.failWrites = true

        let result = await store.upsertRating(for: fixture.movie.id, rating: fixture.rating("Ungespeicherter Entwurf"))

        #expect(!result.isLocallyAccepted)
        if case .localFailure = result {} else { Issue.record("Disk failure must be a local failure.") }
        #expect(fixture.comment(in: store) == nil)
        #expect(store.pendingRatingChangesCount == 0)
        #expect(fixture.cloud.sent.isEmpty)
        let durable = try fixture.journal.entries(groupId: nil)
        #expect(durable.isEmpty)
    }

    @Test func failedJournalWriteDoesNotAcknowledgeAnInMemoryOnlySave() async throws {
        let fixture = try MovieRatingIntegrationFixture()
        defer { fixture.cleanup() }
        let store = fixture.makeStore()
        fixture.journal.failWrites = true

        let result = await store.upsertRating(for: fixture.movie.id, rating: fixture.rating("Nicht angenommen"))

        #expect(!result.isLocallyAccepted)
        if case .localFailure = result {} else { Issue.record("Journal failure must be a local failure.") }
        #expect(fixture.comment(in: store) == nil)
        #expect(fixture.cloud.sent.isEmpty)
        #expect(store.pendingRatingChangesCount == 0)
    }

    @Test func failedAcknowledgementCacheWriteKeepsTheDurableMutationAndRestoresIt() async throws {
        let fixture = try MovieRatingIntegrationFixture()
        defer { fixture.cleanup() }
        let store = fixture.makeStore()
        let result = await store.upsertRating(for: fixture.movie.id, rating: fixture.rating("Journal bleibt maßgeblich"))
        #expect(result == .savedPendingSync)
        fixture.network.online = true
        fixture.fileAccess.failWrites = true

        try await fixture.flush(store)

        #expect(store.pendingRatingChangesCount == 1)
        #expect(store.lastRatingSyncError != nil)
        let durable = try fixture.journal.entries(groupId: nil)
        #expect(durable.count == 1)
        #expect(fixture.cloud.sent.count == 1)
        fixture.fileAccess.failWrites = false
        fixture.network.online = false
        #expect(fixture.comment(in: fixture.makeStore()) == "Journal bleibt maßgeblich")
    }

    @Test func backlogRatingRemainsForbiddenAndCreatesNoJournalEntry() async throws {
        let fixture = try MovieRatingIntegrationFixture()
        defer { fixture.cleanup() }
        let store = fixture.makeStore()
        store.isApplyingCloudUpdate = true
        store.movies = []
        store.backlogMovies = [fixture.movie]
        store.isApplyingCloudUpdate = false

        let result = await store.upsertRating(for: fixture.movie.id, rating: fixture.rating("Gesperrt"))

        #expect(!result.isLocallyAccepted)
        if case .notAllowed = result {} else { Issue.record("Backlog ratings must remain forbidden.") }
        #expect(store.pendingRatingChangesCount == 0)
        #expect(fixture.cloud.sent.isEmpty)
    }
}
