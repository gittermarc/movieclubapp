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
        #expect(await f.nights.apply(move, authority: authority()) == .acceptedPendingSync(move.operationID))
        let current = try #require(f.nights.events(for: f.event.groupId).first)
        let answer = try MovieNightAnswerChange(term: current.termIdentity(), userID: f.member.id,
            userName: f.member.name, decision: .accepted, expectedResponse: nil)
        #expect(await f.nights.answer(answer, authority: authority()) == .acceptedPendingSync(answer.operationID))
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
