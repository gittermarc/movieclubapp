import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct RatingDraftCatalogGenerationTests {
    @Test func heldResultCannotPublishAcrossAtoBtoAOrAfterStop() async throws {
        let fixture = RatingDraftCatalogFixture()
        defer { fixture.dispose() }
        let key = fixture.key()
        let draft = try fixture.seed(key)
        let a = try fixture.scope([key.movieId])
        let b = try fixture.scope([key.movieId], group: "b", activation: UUID())
        let newA = try fixture.scope([key.movieId], activation: UUID(), profile: UUID())
        let model = RatingDraftCatalogModel(store: fixture.store)
        defer { model.stop() }
        fixture.files.holdRead(at: fixture.url(key))
        model.update(scope: a)
        let old = model.snapshot
        let waiting = Task { await fixture.store.loadSummaries(in: a, requestID: old.requestID) }
        _ = try await fixture.files.readGate.whileHeld(operation: waiting) {
            model.update(scope: b)
            #expect(!model.isCurrent(old))
            model.update(scope: newA)
            #expect(!model.isCurrent(old))
            #expect(model.snapshot.scope == newA)
        }
        try await dataSafetyEventually("New activation did not finish its shared read") { model.snapshot.status == .loaded }
        #expect(model.snapshot.scope == newA)
        #expect(model.snapshot.requestID != old.requestID)
        #expect(model.snapshot.summaries.first?.draftID == draft.id)
        #expect(!model.isCurrent(old))
        let current = model.snapshot
        model.stop()
        #expect(model.snapshot.status == .unavailable)
        #expect(model.snapshot.summaries.isEmpty)
        #expect(!model.isCurrent(current))
    }

    @Test func newerScopeCannotReceiveTheOriginalScopesDelayedFailure() async throws {
        let fixture = RatingDraftCatalogFixture()
        defer { fixture.dispose() }
        let aKey = fixture.key()
        let bKey = fixture.key(group: "b", movie: aKey.movieId, reviewer: UUID())
        try fixture.seed(aKey)
        let bDraft = try fixture.seed(bKey)
        fixture.files.failRead(at: fixture.url(aKey), enabled: true)
        fixture.files.holdRead(at: fixture.url(aKey))
        let model = RatingDraftCatalogModel(store: fixture.store)
        defer { model.stop() }
        let a = try fixture.scope([aKey.movieId])
        model.update(scope: a)
        let original = model.snapshot
        let waiting = Task { await fixture.store.loadSummaries(in: a, requestID: original.requestID) }
        _ = try await fixture.files.readGate.whileHeld(operation: waiting) {
            model.update(scope: try fixture.scope([bKey.movieId], group: "b", reviewer: bKey.reviewerId,
                activation: UUID(), profile: UUID()))
        }
        try await dataSafetyEventually("New scope was not loaded independently") { model.snapshot.status == .loaded }
        #expect(model.snapshot.summaries.map(\.key) == [bKey])
        #expect(model.snapshot.summaries.first?.draftID == bDraft.id)
        #expect(model.snapshot.summaries.first?.status == .ready)
        #expect(!model.isCurrent(original))
        #expect(fixture.store.errorMessage(key: aKey) != nil)
    }

    @Test func overlappingCatalogAndEditorLoadsShareOneReadWithoutRestoringAnOldRevision() async throws {
        let fixture = RatingDraftCatalogFixture()
        defer { fixture.dispose() }
        let key = fixture.key()
        let original = try fixture.seed(key)
        let scope = try fixture.scope([key.movieId])
        fixture.files.holdRead(at: fixture.url(key))
        let catalogRead = Task { await fixture.store.loadSummaries(in: scope, requestID: UUID()) }
        let editorRead = Task { @MainActor in
            let draft = try await fixture.store.load(key: key)
            var new = try #require(draft)
            new.revision = UUID()
            new.content.comment = "Editor nach demselben Read"
            try fixture.store.stage(new)
            return new
        }
        _ = try await fixture.files.readGate.whileHeld(operation: catalogRead) {}
        let new = try await editorRead.value
        let final = fixture.store.summaries(in: scope, requestID: UUID())
        #expect(final.summaries.first?.draftID == original.id)
        #expect(final.summaries.first?.revision == new.revision)
        #expect(fixture.files.reads.count == 1)
        #expect(fixture.files.writes == 0)
    }
}
