import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct ClubRatingDraftReadReuseTests {
    @Test func repeatedHomeAndListProjectionAndMetadataRecaptureDoNotReadFilesAgain() async throws {
        let fixture = try RatingDraftCatalogStoresFixture()
        defer { fixture.dispose() }
        let key = fixture.drafts.key(group: nil, movie: fixture.watched.id)
        try fixture.drafts.seed(key)
        fixture.bind()
        try await dataSafetyEventually("The catalog must finish its initial read") { fixture.model.snapshot.status == .loaded }
        let reads = fixture.drafts.files.reads
        let bytes = try fixture.drafts.diskBytes()
        for _ in 0..<30 {
            let context = ClubHomeModel.liveContext(movieStore: fixture.movies, userStore: fixture.users)
            let data = ClubHomeTestFixture()
            let input = ClubHomeSnapshotInput(context: context, movies: fixture.movies.movies,
                events: [], responses: [], goalsByYear: [:], now: data.now,
                calendar: data.calendar, timeZone: data.calendar.timeZone)
            let home = ClubHomeSnapshotBuilder.build(input: input)
            let result = ClubRatingDraftPresentation.project(home: home, catalog: fixture.model.snapshot,
                movies: fixture.movies.movies)
            #expect(result.preview.map(\.id) == [fixture.watched.id])
            #expect(result.resumable.count == 1)
            fixture.bind()
        }
        fixture.movies.isApplyingCloudUpdate = true
        fixture.movies.movies[0].title = "Nur neue Metadaten"
        fixture.movies.isApplyingCloudUpdate = false
        try await dataSafetyEventually("Metadata must be recaptured from the same cache") { fixture.model.snapshot.status == .loaded }
        #expect(fixture.drafts.files.reads == reads)
        #expect(fixture.drafts.files.writes == 0)
        #expect(fixture.drafts.files.removes == 0)
        #expect(try fixture.drafts.diskBytes() == bytes)
        #expect(!fixture.drafts.files.performedOperationOnMainThread)
    }
}
