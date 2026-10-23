import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct RatingContinuationSelectionTests {
    @Test func homeSnapshotOrderIsReusedWithUndatedTitleAndUUIDTiesAndTextAlreadyCounts() throws {
        let f = try RatingContinuationTestFixture()
        defer { f.dispose() }
        let ids = (1...3).map { UUID(uuidString: String(format: "AAAAAAAA-AAAA-4AAA-8AAA-%012d", $0))! }
        let tied = ids.map { Movie(id: $0, title: "Ähnlicher Titel", year: "2020") }
        var text = Movie(title: "Reiner Text", year: "2020")
        text.ratings = [Rating(reviewerId: f.member.id, reviewerName: f.member.name, scores: [:], comment: "Nur Text")]
        f.movies.movies = Array(tied.reversed()) + f.initialMovies + [text]
        let expected = f.movies.movies.filter { f.context.personalRatingContext.status(in: $0) == .missing }
            .sorted(by: ClubHomeSnapshotBuilder.missingRatingOrder).map(\.id)
        let runID = try #require(f.model.start(context: f.context))
        #expect(f.model.run?.remainingIDs == expected)
        #expect(!expected.contains(text.id))
        #expect(expected.filter { ids.contains($0) } == ids)
        #expect(f.model.takeNextRequest(runID: runID)?.movieId == f.initialMovies[0].id)
    }

    @Test func newFilmsAreExcludedAndRemovedRatedOrBacklogTargetsArePermanentlySkipped() throws {
        let f = try RatingContinuationTestFixture()
        defer { f.dispose() }
        var fourth = Movie(title: "Noch einer", year: "2020")
        fourth.groupId = nil
        f.movies.movies.append(fourth)
        let id = try #require(f.model.start(context: f.context))
        let first = try #require(f.model.takeNextRequest(runID: id))
        #expect(first.movieId == f.initialMovies[0].id)
        let later = Movie(title: "Später hinzugefügt", year: "2030", watchedDate: Date(timeIntervalSince1970: 10_000))
        f.movies.movies.append(later)
        f.movies.movies.removeAll { $0.id == f.initialMovies[1].id }
        f.movies.movies[f.movies.movies.firstIndex { $0.id == f.initialMovies[2].id }!].ratings = [
            Rating(reviewerId: f.member.id, reviewerName: f.member.name, scores: [:], comment: "Anderweitig bewertet")
        ]
        f.movies.backlogMovies.append(fourth)
        #expect(f.model.pendingIDs(in: try #require(f.model.run)).isEmpty)
        #expect(f.model.takeNextRequest(runID: id) == nil)
        #expect(f.model.run == nil)
        #expect(f.model.completionMessage?.contains("neuen Durchlauf") == true)
        #expect(f.model.completionMessage?.contains("keine weiteren") == false)
        #expect(!f.nextRequests.contains { $0.movieId == later.id })
    }

    @Test func editingAnExistingContributionMayBeFirstButNoSavedContributionMayFollow() async throws {
        let f = try RatingContinuationTestFixture()
        defer { f.dispose() }
        f.movies.movies[0].ratings = [Rating(reviewerId: f.member.id, reviewerName: f.member.name,
            scores: [:], comment: "Vorhandener Beitrag")]
        let session = await f.makeSession()
        f.register(session)
        session.editor.editComment("Bewusste Änderung")
        await f.advance(session)
        try await dataSafetyEventually("An edited first contribution must close safely") { f.dismissals.count == 1 }
        #expect(f.model.run?.currentMovieID == f.initialMovies[0].id)
        #expect(f.model.run?.remainingIDs == [f.initialMovies[1].id, f.initialMovies[2].id])
        f.didDismiss(session)
        #expect(f.nextRequests.first?.movieId == f.initialMovies[1].id)
        #expect(f.movies.movies[0].ratings.count == 1)
        #expect(f.movies.movies[0].ratings.first?.comment == "Bewusste Änderung")
    }

    @Test func targetsAreResolvedAgainAfterTheCheckpointAndTheActualDismissal() async throws {
        let f = try RatingContinuationTestFixture()
        defer { f.dispose() }
        let session = await f.makeSession()
        f.register(session)
        session.editor.editComment("Erste Bewertung")
        await f.advance(session)
        try await dataSafetyEventually("The first host must wait at the dismissal boundary") { f.dismissals.count == 1 }
        f.movies.movies.removeAll { $0.id == f.initialMovies[1].id }
        let third = try #require(f.movies.movies.firstIndex { $0.id == f.initialMovies[2].id })
        f.movies.movies[third].ratings = [Rating(reviewerId: f.member.id, reviewerName: f.member.name,
            scores: [:], comment: "Inzwischen anderweitig bewertet")]
        #expect(f.nextRequests.isEmpty)
        f.didDismiss(session)
        #expect(f.nextRequests.isEmpty)
        #expect(f.model.run == nil)
        #expect(f.model.completionMessage?.contains("keine weiteren") == true)
    }
}
