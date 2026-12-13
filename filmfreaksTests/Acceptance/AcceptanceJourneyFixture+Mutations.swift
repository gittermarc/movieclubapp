import Foundation
import Testing
@testable import filmfreaks

@MainActor
extension AcceptanceJourneyFixture {
    func event(_ id: UUID) throws -> MovieNightEvent {
        try #require(nights.events(for: group).first { $0.id == id })
    }

    func poll(_ id: UUID) throws -> MovieNightPoll {
        try #require(nights.pollsByGroup[group]?.first { $0.id == id })
    }

    func perform(_ command: MovieNightPollCommand, as user: User) async throws {
        users.selectedUser = user
        let result = await nights.performPoll(command, authority: authority(), now: now)
        #expect(result == .confirmed(command.id))
    }

    func answer(_ event: MovieNightEvent, as user: User,
                decision: MovieNightResponse.Decision) async throws {
        users.selectedUser = user
        let change = try MovieNightAnswerChange(term: event.termIdentity(), userID: user.id,
            userName: user.name, decision: decision,
            expectedResponse: nights.response(for: group, eventId: event.id, userId: user.id), requestedAt: now)
        let result = await nights.answer(change, authority: authority())
        #expect(result == .confirmed(change.operationID))
    }

    func homeSnapshot() -> ClubHomeSnapshot {
        let context = ClubHomeModel.liveContext(movieStore: movies, userStore: users)
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        return ClubHomeSnapshotBuilder.build(input: ClubHomeSnapshotInput(context: context,
            movies: movies.movies, events: nights.events(for: group).map { ClubHomeMovieNightInput(event: $0) },
            responses: (nights.responsesByGroup[group] ?? []).map { ClubHomeMovieNightResponseInput(response: $0) },
            goalsByYear: [:], now: now, calendar: calendar, timeZone: calendar.timeZone))
    }

    func createAndAdoptDatePoll() async throws -> MovieNightPollFinalizationPlan {
        let startMinute = Int64(now.timeIntervalSince1970 / 60) + 60
        let create = try MovieNightPollCommand.createDatePoll(groupID: group, creatorID: member.id,
            title: "Zusammen planen", options: [.init(utcMinute: startMinute), .init(utcMinute: startMinute + 60)],
            planningTimeZoneID: "Europe/Berlin", now: now)
        try await perform(create, as: member)
        guard case .create(let created) = create.mutation else { throw MovieNightPollError.unreadable }
        let poll = try self.poll(created.id)
        let option = try #require(poll.dateContent().options.first)
        for user in [member, namesake] {
            let vote = try MovieNightPollCommand.answer(poll: poll, baseline: nil, memberID: user.id,
                answers: [.init(optionID: option.id, decision: .yes)], now: now)
            try await perform(vote, as: user)
        }
        users.selectedUser = member
        let plan = try MovieNightPollFinalizationPlan(baseline: poll, selectedOptionID: option.id,
            actorID: member.id, actorName: member.name, memberIDs: Set(users.users.map(\.id)),
            ballots: nights.pollBallotsByGroup[group] ?? [], now: now)
        let result = await nights.finalizePoll(plan, authority: authority(), now: now)
        #expect(result == .confirmed(plan.operationID))
        return plan
    }

    func createAndAdoptFilmPoll(event: MovieNightEvent) async throws -> MovieNightPollFinalizationPlan {
        let options = [backlog, alternative].map { MovieNightPollFilmOption(movieRef: MovieNightMovieRef(movie: $0)) }
        let create = try MovieNightPollCommand.createFilmPoll(event: event, creatorID: member.id,
            title: "Zusammen auswählen", options: options, now: now)
        try await perform(create, as: member)
        let poll = try self.poll(create.id)
        for user in [member, namesake] {
            let vote = try MovieNightPollCommand.approveFilms(poll: poll, baseline: nil, memberID: user.id,
                favoriteOptionIDs: [options[0].id], now: now)
            try await perform(vote, as: user)
        }
        users.selectedUser = member
        let plan = try MovieNightPollFinalizationPlan(baseline: poll, selectedOptionID: options[0].id,
            actorID: member.id, actorName: member.name, memberIDs: Set(users.users.map(\.id)),
            ballots: nights.pollBallotsByGroup[group] ?? [],
            candidates: MovieNightFilmPollCandidates(groupID: group,
                backlogMovies: movies.backlogMovies, watchedMovies: movies.movies),
            event: event, method: .leader, now: now)
        let result = await nights.finalizePoll(plan, authority: authority(), now: now)
        #expect(result == .confirmed(plan.operationID))
        return plan
    }
}
