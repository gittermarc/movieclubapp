import Foundation
import Testing
@testable import filmfreaks

/// Unlike the fixed pair used in AcceptancePlanningJourneyTests the second
/// slot here comes only from the successful search action in this run.
@MainActor
extension AcceptanceJourneyFixture {
    func rescheduledRound() async throws -> MovieNightEvent {
        let plan = try await createAndAdoptDatePoll()
        let initial = try event(plan.resultEvent.id)
        for user in [member, namesake] {
            try await answer(initial, as: user, decision: .accepted)
        }
        let answers = nights.responsesByGroup[group] ?? []
        try #require(answers.count == 2)
        users.selectedUser = member
        let shift = MovieNightEventChange(baseline: initial,
            proposedStart: initial.proposedStart.addingTimeInterval(3_600), requestedAt: now)
        let result = await nights.apply(shift, authority: authority())
        try #require(result == .confirmed(shift.operationID))
        let moved = try event(initial.id)
        #expect(moved.proposedStart != initial.proposedStart && !moved.hasExplicitScheduling)
        #expect(nights.responsesByGroup[group] == answers)
        #expect(answers.allSatisfy {
            MovieNightEffectiveResponses.project(event: moved, response: $0).validity == .needsAnswer
        })
        try await answer(moved, as: member, decision: .accepted)
        try await answer(moved, as: namesake, decision: .declined)
        users.selectedUser = member
        let establish = MovieNightEventChange(baseline: moved, scheduling: .establish, requestedAt: now)
        let scheduled = await nights.establish(establish, authority: authority())
        try #require(scheduled == .confirmed(establish.operationID))
        return try event(initial.id)
    }

    private func publishChoices(for target: MovieNightEvent, movieID: UUID) async throws -> MovieNightPoll {
        let identity = MovieNightPresentationIdentity(movies: movies, users: users, nights: nights)
        let model = MovieNightFilmPollCreateModel(authority: authority(), nights: nights,
            movies: movies, users: users, eventID: target.id,
            makeAuthority: { self.authority() }, now: { self.now }, presentationIdentity: identity)
        let instant = now
        let filters = MovieSelectionFilterSession(reader: .init { _ in .init(status: .missing) },
            enrichment: MovieSelectionEnrichmentModel(now: { instant }),
            providerReader: .init { _, _ in .init(country: nil, outcome: .unknown, status: .missing, cachedAt: nil) },
            now: { instant })
        func picker() -> MovieNightPollPickerSnapshot {
            MovieNightPollPickerSnapshot(model: model, filters: filters, search: "")
        }
        filters.bindActivationSources(movies: movies, users: users, metadata: nil)
        filters.update(movies: picker().sourceMovies,
            context: .init(context: movies.ratingWriteContext,
                memberID: users.selectedUser?.id, profileActivationID: users.groupActivationID))

        let view = picker()
        let input = try #require(view.request.input)
        let ranked = input.calculate()
        #expect(input.acceptedMemberIDs == Set([member.id]))
        #expect(ranked.hasEvidence && ranked.coverage == 1 && ranked.acceptedCount == 1)
        #expect(view.rows(using: nil).map(\.id) == [backlog.id, movieID])
        #expect(view.rows(using: ranked).map(\.id) == [movieID, backlog.id])
        #expect(model.draft.selectedMovieIDs.isEmpty && !model.canSave)
        try #require(view.toggle(backlog.id, search: ""))
        try #require(picker().toggle(movieID, search: ""))
        #expect(model.selectedRows.map(\.id) == [backlog.id, movieID])
        model.confirmTarget()
        #expect(!model.canSave)
        model.edit { $0.confirmsCandidates = true }
        try #require(model.canSave)
        await model.save()
        let id = try #require(model.publishedPollID)
        return try poll(id)
    }

    func adoptRecommendation(for target: MovieNightEvent, movieID: UUID) async throws -> MovieNightEvent {
        let poll = try await publishChoices(for: target, movieID: movieID)
        let options = try poll.filmContent().options
        #expect(options.map { $0.movieRef.movieId } == [backlog.id, movieID])
        let chosen = try #require(options.first { $0.movieRef.movieId == movieID })
        for user in [member, namesake] {
            let vote = try MovieNightPollCommand.approveFilms(poll: poll, baseline: nil, memberID: user.id,
                favoriteOptionIDs: [chosen.id], now: now)
            try await perform(vote, as: user)
        }
        users.selectedUser = member
        let unadopted = try event(target.id)
        #expect(unadopted.suggestedMovie == nil)
        let plan = try MovieNightPollFinalizationPlan(baseline: poll, selectedOptionID: chosen.id,
            actorID: member.id, actorName: member.name, memberIDs: Set(users.users.map(\.id)),
            ballots: nights.pollBallotsByGroup[group] ?? [],
            candidates: MovieNightFilmPollCandidates(groupID: group,
                backlogMovies: movies.backlogMovies, watchedMovies: movies.movies),
            event: unadopted, method: .leader, now: now)
        let result = await nights.finalizePoll(plan, authority: authority(), now: now)
        try #require(result == .confirmed(plan.operationID))
        let adopted = try event(target.id)
        #expect(adopted.suggestedMovie?.movieId == movieID)
        #expect(try adopted.termIdentity() == target.termIdentity())
        return adopted
    }
}
