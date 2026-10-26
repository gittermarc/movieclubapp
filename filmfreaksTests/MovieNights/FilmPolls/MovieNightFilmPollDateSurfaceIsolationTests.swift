import Foundation
import Testing
@testable import filmfreaks

struct MovieNightFilmPollDateSurfaceIsolationTests {
    @Test func explicitDateFilterKeepsItsExistingFlowWhileSharedDomainRetainsFilmAndUnknownPolls() throws {
        let datePoll = try PollTestSupport.poll()
        let event = MovieNightEvent(groupId: datePoll.groupId,
            proposedStart: PollTestSupport.now, createdAt: PollTestSupport.now,
            updatedAt: PollTestSupport.now, proposerUserId: PollTestSupport.creator,
            proposerName: "Ersteller")
        let options = ["Film A", "Film B"].map { title in
            MovieNightPollFilmOption(movieRef: MovieNightMovieRef(movieId: UUID(),
                title: title, year: "2026", posterPath: nil, tmdbId: nil))
        }
        let command = try MovieNightPollCommand.createFilmPoll(event: event,
            creatorID: PollTestSupport.creator, title: "Filmauswahl", options: options,
            now: PollTestSupport.now)
        guard case .create(let filmPoll) = command.mutation else {
            Issue.record("Film publication must remain a shared poll")
            return
        }
        let unknown = MovieNightPoll(schemaVersion: 99, id: UUID(), groupId: datePoll.groupId,
            creatorID: datePoll.creatorID, title: datePoll.title, note: datePoll.note,
            createdAt: datePoll.createdAt, updatedAt: datePoll.updatedAt, payload: datePoll.payload,
            statusPayload: datePoll.statusPayload, resultEventID: UUID(), revision: UUID())
        let polls = [datePoll, filmPoll, unknown]
        let projection = MovieNightPollListProjection.project(polls: polls, ballots: [],
            memberIDs: [PollTestSupport.creator], ownMemberID: PollTestSupport.creator,
            now: PollTestSupport.now, filter: .dates)

        #expect(projection.open.map(\.id) == [datePoll.id])
        #expect(projection.history.isEmpty)
        let all = MovieNightPollListProjection.project(polls: polls, ballots: [],
            memberIDs: [PollTestSupport.creator], ownMemberID: PollTestSupport.creator,
            now: PollTestSupport.now, events: [event])
        #expect(Set(all.open.map(\.id)) == [datePoll.id, filmPoll.id])
        #expect(all.history.map(\.id) == [unknown.id])
        #expect(polls.count == 3)
        #expect(polls[1] == filmPoll)
        #expect(filmPoll.issue == nil)
        #expect(unknown.issue != nil)
    }
}
