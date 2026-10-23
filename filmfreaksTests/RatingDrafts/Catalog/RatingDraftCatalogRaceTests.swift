import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct RatingDraftCatalogRaceTests {
    @Test func delayedColdReadPublishesNewerPendingEditAndDoesNotClearItsFailure() async throws {
        let fixture = RatingDraftCatalogFixture()
        defer { fixture.dispose() }
        let warm = fixture.key()
        let cold = fixture.key()
        let old = try fixture.seed(warm)
        try fixture.seed(cold)
        _ = try await fixture.store.load(key: warm)
        var pending = old
        pending.revision = UUID()
        pending.updatedAt = old.updatedAt.addingTimeInterval(10)
        pending.content.comment = "Neu, während der Kaltstart wartet"
        let scope = try fixture.scope([warm.movieId, cold.movieId])
        fixture.files.holdRead(at: fixture.url(cold))
        let reading = Task { await fixture.store.loadSummaries(in: scope, requestID: UUID()) }
        let result = try await fixture.files.readGate.whileHeld(operation: reading) {
            try fixture.store.stage(pending)
            let duringRead = fixture.store.summaries(in: scope, requestID: UUID())
            #expect(duringRead.status == .loading)
            #expect(duringRead.summaries.first(where: { $0.key == warm })?.revision == pending.revision)
        }
        #expect(result.summaries.first(where: { $0.key == warm })?.revision == pending.revision)
        #expect(fixture.store.latestDraft(key: warm) == pending)
        #expect(fixture.files.reads.filter { $0 == fixture.url(warm) }.count == 1)
        fixture.files.failWrites = true
        do { try await fixture.store.flush(key: warm); Issue.record("Expected a write failure") }
        catch { #expect(error is RatingDraftCatalogFileAccess.Failure) }
        let failedRevision = fixture.store.catalogRevision
        let failed = await fixture.store.loadSummaries(in: scope, requestID: UUID())
        let message = try #require(fixture.store.errorMessage(key: warm))
        #expect(failed.status == .partial)
        #expect(failed.summaries.first(where: { $0.key == warm })?.status == .failed(message))
        #expect(fixture.store.catalogRevision == failedRevision)
        fixture.files.failWrites = false
        try await fixture.store.flush(key: warm)
        #expect(fixture.store.catalogRevision > failedRevision)
        #expect(fixture.store.summaries(in: scope, requestID: UUID()).status == .loaded)
    }

    @Test func removalQueuedBehindColdReadCannotBeUndoneByItsLatePublication() async throws {
        let fixture = RatingDraftCatalogFixture()
        defer { fixture.dispose() }
        let warm = fixture.key()
        let cold = fixture.key()
        let draft = try fixture.seed(warm)
        try fixture.seed(cold)
        _ = try await fixture.store.load(key: warm)
        let model = RatingDraftCatalogModel(store: fixture.store)
        defer { model.stop() }
        fixture.files.holdRead(at: fixture.url(cold))
        model.update(scope: try fixture.scope([warm.movieId, cold.movieId]))
        let remove = Task {
            try await fixture.files.readGate.started.wait()
            return try await fixture.store.remove(key: warm, matchingRevision: draft.revision)
        }
        let removed = try await fixture.files.readGate.whileHeld(operation: remove) {
            #expect(model.snapshot.summaries.first(where: { $0.key == warm })?.draftID == draft.id)
        }
        #expect(removed)
        try await dataSafetyEventually("Catalog did not finish the cold read") { model.snapshot.status == .loaded }
        #expect(!model.snapshot.summaries.contains { $0.key == warm })
        let result = await fixture.store.loadSummaries(in: try fixture.scope([warm.movieId, cold.movieId]), requestID: UUID())
        #expect(!result.summaries.contains { $0.key == warm })
        let restarted = fixture.restart()
        let missing = try await restarted.load(key: warm)
        #expect(missing == nil)
    }

    @Test func failedRemoveReissuesTheRetainedDraftAndCatalogObservesFailureAndRecovery() async throws {
        let fixture = RatingDraftCatalogFixture()
        defer { fixture.dispose() }
        let key = fixture.key()
        _ = try await fixture.store.load(key: key)
        let draft = RatingDraftStorageTestFixtures.draft(key: key)
        try fixture.store.stage(draft)
        let model = RatingDraftCatalogModel(store: fixture.store)
        defer { model.stop() }
        model.update(scope: try fixture.scope([key.movieId]))
        let before = fixture.store.catalogRevision
        fixture.files.failRemoves = true
        do {
            _ = try await fixture.store.remove(key: key, matchingRevision: draft.revision)
            Issue.record("Expected remove to fail")
        } catch { #expect(error is RatingDraftCatalogFileAccess.Failure) }
        #expect(fixture.store.catalogRevision > before)
        #expect(model.snapshot.summaries.first?.revision == draft.revision)
        let failedSummary = try #require(model.snapshot.summaries.first)
        if case .failed = failedSummary.status {} else { Issue.record("Missing retained draft error") }
        let afterFailure = fixture.store.catalogRevision
        fixture.files.failRemoves = false
        try await fixture.store.flush(key: key)
        #expect(fixture.files.writes == 1)
        #expect(fixture.store.catalogRevision > afterFailure)
        #expect(model.snapshot.summaries.first?.status == .ready)
        let restored = try await fixture.restart().load(key: key)
        #expect(restored == draft)
        let revisionBeforeNoOp = fixture.store.catalogRevision
        try fixture.store.stage(draft)
        let notRemoved = try await fixture.store.remove(key: key, matchingRevision: UUID())
        #expect(!notRemoved)
        #expect(fixture.store.catalogRevision == revisionBeforeNoOp)
    }

    @Test func failedOldRemoveCannotReplaceNewerEditOrPublishItsError() async throws {
        let fixture = RatingDraftCatalogFixture()
        defer { fixture.dispose() }
        let key = fixture.key()
        let old = try fixture.seed(key)
        _ = try await fixture.store.load(key: key)
        fixture.files.failRemoves = true
        fixture.files.holdNextRemove()
        let removing = Task { () -> Bool in
            do { return try await fixture.store.remove(key: key, matchingRevision: old.revision) }
            catch { return false }
        }
        var newer = old
        newer.revision = UUID()
        newer.content.comment = "Neue Revision während einer alten fehlgeschlagenen Entfernung"
        _ = try await fixture.files.removeGate.whileHeld(operation: removing) {
            try fixture.store.stage(newer)
        }
        #expect(fixture.store.latestDraft(key: key) == newer)
        #expect(fixture.store.errorMessage(key: key) == nil)
        fixture.files.failRemoves = false
        try await fixture.store.flush(key: key)
        let restored = try await fixture.restart().load(key: key)
        #expect(restored == newer)
    }
}
