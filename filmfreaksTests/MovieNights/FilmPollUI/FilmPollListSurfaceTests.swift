import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct FilmPollListSurfaceTests {
    @Test func sharedListAndTypeFiltersPreserveBothKindsAndProtectedUnreadableRows() async throws {
        try await withPlanningFixture { f in
            let film = try await FilmPollTestSupport.seed(f)
            let date = try PollTestSupport.poll()
            let unknown = MovieNightPoll(schemaVersion: 99, id: UUID(), groupId: date.groupId,
                creatorID: date.creatorID, title: date.title, note: date.note,
                createdAt: date.createdAt, updatedAt: date.updatedAt, payload: date.payload,
                statusPayload: date.statusPayload, resultEventID: UUID(), revision: UUID())
            let polls = [date, film, unknown]
            let members: Set<UUID> = [f.member.id, f.namesake.id]
            let candidates = MovieNightFilmPollCandidates(groupID: f.group, backlogMovies: f.movies.backlogMovies)
            let all = MovieNightPollListProjection.project(polls: polls, ballots: [],
                memberIDs: members, ownMemberID: f.member.id, now: PollTestSupport.now,
                events: [f.event], candidates: candidates)
            let dates = MovieNightPollListProjection.project(polls: polls, ballots: [],
                memberIDs: members, ownMemberID: f.member.id, now: PollTestSupport.now,
                events: [f.event], candidates: candidates, filter: .dates)
            let films = MovieNightPollListProjection.project(polls: polls, ballots: [],
                memberIDs: members, ownMemberID: f.member.id, now: PollTestSupport.now,
                events: [f.event], candidates: candidates, filter: .films)
            let unreadable = MovieNightPollListProjection.project(polls: polls, ballots: [],
                memberIDs: members, ownMemberID: f.member.id, now: PollTestSupport.now,
                events: [f.event], candidates: candidates, filter: .unreadable)
            #expect(Set(all.open.map(\.id)) == [date.id, film.id])
            #expect(all.history.map(\.id) == [unknown.id])
            #expect(dates.open.map(\.id) == [date.id] && dates.history.isEmpty)
            #expect(films.open.map(\.id) == [film.id] && films.history.isEmpty)
            #expect(unreadable.open.isEmpty && unreadable.history.map(\.id) == [unknown.id])
            #expect(films.open.first?.kind == .film)
            #expect(films.open.first?.ownAnswerText?.lowercased().contains("noch nicht") == true)
        }
    }

    @Test func listDistinguishesExplicitEmptySubmissionWithdrawalAndTerminalTargetWithoutMutation() async throws {
        try await withPlanningFixture { f in
            let poll = try await FilmPollTestSupport.seed(f)
            let model = FilmPollUISupport.ballot(poll, f)
            model.chooseNoFavorites()
            _ = await model.save()
            let submitted = try await f.local.loadConfirmed()
            let answered = project(poll, f)
            #expect(answered.open.first?.ownAnswerText?.contains("Keine Favoriten") == true)
            #expect(answered.open.first?.openAnswerCount == 0)
            _ = await model.withdraw()
            let open = project(poll, f)
            #expect(open.open.first?.ownAnswerText != answered.open.first?.ownAnswerText)
            var cancelled = f.event
            cancelled.status = .cancelled
            f.nights.eventsByGroup[f.group] = [cancelled]
            let history = project(poll, f)
            #expect(history.open.isEmpty && history.history.first?.id == poll.id)
            #expect(history.history.first?.openAnswerCount == 0)
            let stillSaved = try await f.local.loadConfirmed()
            #expect(stillSaved.eventsByGroup == submitted.eventsByGroup)
            #expect(stillSaved.pollsByGroup == submitted.pollsByGroup)
            #expect(stillSaved.pollRecords.count == submitted.pollRecords.count + 1)
        }
    }

    private func project(_ poll: MovieNightPoll, _ f: CompletionWorkflowFixture) -> MovieNightPollListProjection {
        .project(polls: [poll], ballots: f.nights.pollBallotsByGroup[f.group] ?? [],
            memberIDs: [f.member.id, f.namesake.id], ownMemberID: f.member.id,
            now: PollTestSupport.now, events: f.nights.eventsByGroup[f.group] ?? [],
            candidates: .init(groupID: f.group, backlogMovies: f.movies.backlogMovies), filter: .films)
    }
}
