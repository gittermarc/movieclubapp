import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct RatingDraftCatalogFailureTests {
    @Test func corruptFutureAndMismatchedFilesStayProblemsBesideReadableDrafts() async throws {
        let fixture = RatingDraftCatalogFixture()
        defer { fixture.dispose() }
        let good = fixture.key()
        let corrupt = fixture.key()
        let future = fixture.key()
        let mismatch = fixture.key()
        let draft = try fixture.seed(good)
        try AtomicRatingDraftFileAccess().writeDataAtomically(Data("broken".utf8), to: fixture.url(corrupt))
        let encoded = try JSONEncoder().encode(RatingDraftStorageTestFixtures.draft(key: future))
        var object = try #require(JSONSerialization.jsonObject(with: encoded) as? [String: Any])
        object["schemaVersion"] = 99
        try AtomicRatingDraftFileAccess().writeDataAtomically(JSONSerialization.data(withJSONObject: object), to: fixture.url(future))
        try AtomicRatingDraftFileAccess().writeDataAtomically(JSONEncoder().encode(draft), to: fixture.url(mismatch))
        let before = try fixture.diskBytes()
        let scope = try fixture.scope(Set([good, corrupt, future, mismatch].map(\.movieId)))

        let result = await fixture.store.loadSummaries(in: scope, requestID: UUID())

        #expect(result.status == .partial)
        #expect(result.summaries.count == 4)
        #expect(result.summaries.first(where: { $0.key == good })?.draftID == draft.id)
        for key in [corrupt, future, mismatch] {
            let summary = try #require(result.summaries.first { $0.key == key })
            if case .failed(let message) = summary.status { #expect(!message.isEmpty) }
            else { Issue.record("An unreadable file must remain an explicit problem") }
            #expect(summary.draftID == nil)
            #expect(summary.revision == nil)
            #expect(summary.updatedAt == nil)
            #expect(!summary.canResume)
        }
        let readCount = fixture.files.reads.count
        _ = await fixture.store.loadSummaries(in: scope, requestID: UUID())
        #expect(fixture.files.reads.count == readCount)
        #expect(try fixture.diskBytes() == before)
        #expect(fixture.files.writes == 0)
        #expect(fixture.files.removes == 0)
    }

    @Test func allFailedIsNeverAnEmptySuccessAndExplicitReadRetryDoesNotWrite() async throws {
        let fixture = RatingDraftCatalogFixture()
        defer { fixture.dispose() }
        let key = fixture.key()
        let draft = try fixture.seed(key)
        let scope = try fixture.scope([key.movieId])
        fixture.files.failRead(at: fixture.url(key), enabled: true)
        let model = RatingDraftCatalogModel(store: fixture.store)
        defer { model.stop() }
        model.update(scope: scope)
        try await dataSafetyEventually("Read failure was not published") { model.snapshot.status == .failed }
        #expect(model.snapshot.summaries.count == 1)
        let failed = model.snapshot
        fixture.files.failRead(at: fixture.url(key), enabled: false)
        model.update(scope: scope)
        #expect(model.snapshot == failed)
        #expect(fixture.files.reads.count == 1)
        model.retryFailedReads()
        #expect(!model.isCurrent(failed))
        try await dataSafetyEventually("Explicit read retry did not recover") { model.snapshot.status == .loaded }
        #expect(model.snapshot.summaries.first?.draftID == draft.id)
        #expect(fixture.files.reads.count == 2)
        #expect(fixture.files.writes == 0)
        #expect(fixture.files.removes == 0)
    }
}
