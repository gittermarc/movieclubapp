import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightPlanningDataSafetyTests {
    @Test func planningAndAnswersPreserveUnknownDatesRatingsDraftFilesAndBothMovieOutboxesExactly() async throws {
        let f = try CompletionStoreFixture()
        try await f.prepare()
        let protected = try await CompletionProtectedData.prepare(f)
        let control = CompletionWorkflowControl()
        let authority = {
            MovieNightPlanningAuthority(movies: f.movies, users: f.users, nights: f.nights,
                authorization: { _ in control.currentAuthorization() }, verify: { _ in try await control.verify() })
        }
        let watched = f.movies.movies
        let backlog = f.movies.backlogMovies
        let files = try f.movieFileBytes()
        let move = MovieNightEventChange(baseline: f.event, proposedStart: f.event.proposedStart.addingTimeInterval(86_400))
        let moveResult = await f.nights.apply(move, authority: authority())
        let expectedMoveResult: MovieNightPlanningOutcome = .acceptedPendingSync(move.operationID)
        #expect(moveResult == expectedMoveResult)
        let currentEvents = f.nights.events(for: f.event.groupId)
        let current = try #require(currentEvents.first)
        let answer = try MovieNightAnswerChange(term: current.termIdentity(), userID: f.member.id,
            userName: f.member.name, decision: .accepted, expectedResponse: nil)
        let answerResult = await f.nights.answer(answer, authority: authority())
        let expectedAnswerResult: MovieNightPlanningOutcome = .acceptedPendingSync(answer.operationID)
        #expect(answerResult == expectedAnswerResult)
        #expect(f.movies.movies == watched)
        #expect(f.movies.backlogMovies == backlog)
        let containsUnknownWatchedDate = f.movies.movies.contains(where: { $0.watchedDate == nil })
        #expect(containsUnknownWatchedDate)
        let filesAfterPlanning = try f.movieFileBytes()
        #expect(filesAfterPlanning == files)
        try await protected.verify(f)
        await f.cleanup()
    }
}
