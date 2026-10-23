import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct RatingDraftCatalogReadingTests {
    @Test func coldCatalogReadsOnlyAllowedKeysAndRetainsEveryExcludedFile() async throws {
        let fixture = RatingDraftCatalogFixture()
        defer { fixture.dispose() }
        let valid = fixture.key()
        let removed = fixture.key()
        let backlog = fixture.key()
        let otherMember = fixture.key(movie: valid.movieId, reviewer: UUID())
        let otherGroup = fixture.key(group: "other", movie: valid.movieId)
        let expected = try fixture.seed(valid)
        for key in [removed, backlog, otherMember, otherGroup] { try fixture.seed(key) }
        let before = try fixture.diskBytes()
        let scope = try fixture.scope([valid.movieId])
        let requestID = UUID()

        let result = await fixture.store.loadSummaries(in: scope, requestID: requestID)

        #expect(result.status == .loaded)
        #expect(result.scope == scope)
        #expect(result.requestID == requestID)
        #expect(result.summaries == [RatingDraftSummary(key: valid, draftID: expected.id,
            revision: expected.revision, updatedAt: expected.updatedAt, status: .ready)])
        #expect(fixture.files.reads == [fixture.url(valid)])
        #expect(fixture.files.writes == 0)
        #expect(fixture.files.removes == 0)
        #expect(!fixture.files.performedOperationOnMainThread)
        #expect(try fixture.diskBytes() == before)
    }

    @Test func groupsMembersLocalAndNamedDefaultHaveIndependentCatalogsAfterRestart() async throws {
        let fixture = RatingDraftCatalogFixture()
        defer { fixture.dispose() }
        let movie = UUID()
        let otherReviewer = UUID()
        let keys = [fixture.key(group: nil, movie: movie), fixture.key(group: "default", movie: movie),
                    fixture.key(group: "a", movie: movie), fixture.key(group: "b", movie: movie),
                    fixture.key(group: "a", movie: movie, reviewer: otherReviewer)]
        var drafts: [RatingDraftKey: RatingDraft] = [:]
        for key in keys { drafts[key] = try fixture.seed(key) }
        let restarted = fixture.restart()
        for key in keys {
            let scope = try fixture.scope([movie], group: key.groupId, reviewer: key.reviewerId)
            let result = await restarted.loadSummaries(in: scope, requestID: UUID())
            #expect(result.summaries.map(\.key) == [key])
            #expect(result.summaries.first?.draftID == drafts[key]?.id)
        }
        #expect(Set(fixture.files.reads).count == keys.count)
        #expect(fixture.files.writes == 0)
        #expect(fixture.files.removes == 0)
    }

    @Test func absentAndUnchangedMeasurementsCreateNoDirectoriesOrFurtherReads() async throws {
        let fixture = RatingDraftCatalogFixture()
        defer { fixture.dispose() }
        let scope = try fixture.scope([UUID(), UUID(), UUID()])
        let first = await fixture.store.loadSummaries(in: scope, requestID: UUID())
        #expect(first.status == .loaded)
        #expect(first.summaries.isEmpty)
        #expect(fixture.files.reads.count == 3)
        let revision = fixture.store.catalogRevision
        for _ in 0..<10 {
            let result = await fixture.store.loadSummaries(in: scope, requestID: UUID())
            #expect(result.summaries.isEmpty)
            #expect(result.status == .loaded)
        }
        #expect(fixture.store.catalogRevision == revision)
        #expect(fixture.files.reads.count == 3)
        #expect(!FileManager.default.fileExists(atPath: fixture.root.path))
        #expect(fixture.files.writes == 0)
        #expect(fixture.files.removes == 0)
    }

    @Test func metadataOrderingIsStableForEqualAndDifferentTimestamps() async throws {
        let fixture = RatingDraftCatalogFixture()
        defer { fixture.dispose() }
        let ids = ["00000000-0000-0000-0000-000000000003", "00000000-0000-0000-0000-000000000002",
                   "00000000-0000-0000-0000-000000000001"].compactMap(UUID.init(uuidString:))
        for id in ids { try fixture.seed(fixture.key(movie: id)) }
        let scope = try fixture.scope(Set(ids))
        _ = await fixture.store.loadSummaries(in: scope, requestID: UUID())
        var latest = try #require(fixture.store.latestDraft(key: fixture.key(movie: ids[0])))
        latest.updatedAt = latest.updatedAt.addingTimeInterval(1)
        latest.revision = UUID()
        try fixture.store.stage(latest)
        let result = fixture.store.summaries(in: scope, requestID: UUID())
        #expect(result.summaries.map { $0.key.movieId } == [ids[0], ids[2], ids[1]])
    }
}
