import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieRatingCompactFormPersistenceTests {
    @Test func changingOnlyFazitAndCommentPreservesEveryHiddenSavedCriterion() async throws {
        let fixture = try MovieRatingIntegrationFixture()
        defer { fixture.cleanup() }
        let scores: [RatingCriterion: Int] = [
            .action: 3, .emotion: 2, .suspense: 1, .humor: 0,
            .music: 3, .ambition: 2, .erotic: 0
        ]
        let baseline = Rating(
            reviewerId: fixture.reviewerID, reviewerName: "Marc", scores: scores,
            comment: "Bisheriger Kommentar", fazitScore: 6
        )
        var seeded = fixture.movie
        seeded.ratings = [baseline]
        try fixture.persistence.saveMoviesImmediately([seeded], groupId: nil)
        let movies = fixture.makeStore(useCloud: false)
        let users = fixture.makeFlowUsers()
        let session = fixture.makeFlowSession(movieStore: movies, draftStore: fixture.makeFlowDraftStore())
        await session.activate(movieStore: movies, userStore: users)

        session.editor.editFazit(9)
        session.editor.editComment("  Neuer Kommentar, Kriterien bleiben eingeklappt.  ")
        let result = await session.save(movieStore: movies, userStore: users)

        #expect(result == .saved)
        let accepted = try #require(movies.movies.first?.ratings.first)
        #expect(accepted.id == baseline.id)
        #expect(accepted.scores == scores)
        #expect(accepted.fazitScore == 9)
        #expect(accepted.comment == "Neuer Kommentar, Kriterien bleiben eingeklappt.")
        #expect(accepted.averageStars == baseline.averageStars)
        #expect(accepted.averageScoreNormalizedTo10 == baseline.averageScoreNormalizedTo10)
        #expect(!session.editor.hasPendingChanges)
        #expect(!session.shouldDismiss)
        #expect(session.feedbackText == MovieRatingSaveResult.saved.feedbackText)
        #expect(fixture.makeStore(useCloud: false).movies.first?.ratings.first?.scores == scores)
    }

    @Test(arguments: [true, false])
    func compactFazitOrTextOnlySubmissionDoesNotInventCriteriaScores(fazitOnly: Bool) async throws {
        let fixture = try MovieRatingIntegrationFixture()
        defer { fixture.cleanup() }
        let movies = fixture.makeStore(useCloud: false)
        let users = fixture.makeFlowUsers()
        let session = fixture.makeFlowSession(movieStore: movies, draftStore: fixture.makeFlowDraftStore())
        await session.activate(movieStore: movies, userStore: users)
        if fazitOnly {
            session.editor.editFazit(8)
        } else {
            session.editor.editComment("  Ein vollständiger reiner Textbeitrag.  ")
        }

        let result = await session.save(movieStore: movies, userStore: users)

        #expect(result == .saved)
        let accepted = try #require(movies.movies.first?.ratings.first)
        #expect(accepted.scores.count == 7)
        #expect(accepted.scores.values.allSatisfy { $0 == 0 })
        #expect(accepted.averageStars == nil)
        #expect(accepted.averageScoreNormalizedTo10 == nil)
        #expect(movies.movies.first?.averageRating == nil)
        #expect(accepted.fazitScore == (fazitOnly ? 8 : nil))
        #expect(movies.movies.first?.averageFazit == (fazitOnly ? 8 : nil))
        #expect(accepted.comment == (fazitOnly ? nil : "Ein vollständiger reiner Textbeitrag."))
        #expect(!session.editor.hasDraft)
        #expect(!session.shouldDismiss)
    }
}
