#if targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct CollectionExportSubmissionTests {
    @Test(arguments: [false, true])
    func projectAcceptedChangesOnlyAndNeverRecreateDeletedRows(pending: Bool) async throws {
        let rig = try CollectionExportDurabilitySetup(pendingSync: pending)
        defer { rig.fixture.cleanup() }
        rig.users.selectedUser = rig.users.users.first
        let movies = rig.movies
        let fixture = rig.fixture
        let id = fixture.movie.id
        let expected: MovieRatingSaveResult = pending ? .savedPendingSync : .saved
        let initial = try await project(rig)
        #expect(initial.review.ratingCount == 0)
        let saved = await movies.upsertRating(for: id, rating: fixture.rating("Erste Fassung"))
        try #require(saved == expected)
        let replaced = await movies.upsertRating(for: id, rating: fixture.rating("Gespeichert"))
        try #require(replaced == expected)
        let approved = try await project(rig)
        #expect(approved.review.ratingCount == 1)
        #expect(approved.document.films.first?.ratings.first?.comment == "Gespeichert")

        fixture.fileAccess.failWrites = !pending
        fixture.journal.failWrites = pending
        let edit = await movies.upsertRating(for: id, rating: fixture.rating("Abgelehnt"))
        let deletion = await movies.deleteRating(for: id, reviewerId: fixture.reviewerID)
        fixture.fileAccess.failWrites = false
        fixture.journal.failWrites = false
        guard case .localFailure = edit, case .localFailure = deletion else {
            Issue.record("A failed durable write must not become a published edit or deletion.")
            return
        }
        let retained = try await project(rig)
        #expect(retained == approved)

        let removed = await movies.deleteRating(for: id, reviewerId: fixture.reviewerID)
        try #require(removed == expected)
        let cleared = try await project(rig)
        #expect(cleared == initial)
        #expect(approved.document.films.first?.ratings.first?.comment == "Gespeichert")
        #expect(fixture.cloud.sent.isEmpty)
        #expect(fixture.loader.requestedGroups.isEmpty)
    }

    private func project(_ rig: CollectionExportDurabilitySetup) async throws -> CollectionExportProjection {
        let source = try rig.capture().get()
        let inventory = try await source.validated()
        let options = CollectionExportOptions(movies: .watched, ratings: .mine, comments: true)
        let result = try await CollectionExportProjector.project(
            inventory, options: options, time: CollectionExportProjectionFixture.time()
        )
        try #require(rig.isCurrent(source))
        return result
    }
}
#endif
