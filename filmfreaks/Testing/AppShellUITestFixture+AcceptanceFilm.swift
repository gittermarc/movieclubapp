#if DEBUG
import Foundation

extension AppShellUITestFixture {
    func prepareAcceptanceFilmPoll(applyFilm: Bool) async throws {
        if AppShellUITestConfiguration.usesRecommendationJourney {
            guard !applyFilm else { throw MovieNightPlanningError.invalidContext }
            try await prepareFilmPoll(firstMovieID: confirmedRecommendationID(), applyFilm: false)
        } else {
            try await prepareFilmPoll(firstMovieID: Self.backlogID, applyFilm: applyFilm)
        }
    }

    /// Read the actual Quick Add identity. A missing file, a duplicate, a different
    /// collection or the legacy fixed option cannot satisfy this precondition.
    func confirmedRecommendationID() throws -> UUID {
        let alternative = AppShellUITestAcceptanceData.alternativeID
        let backlog = movieStore.backlogMovies
        guard AppShellUITestConfiguration.usesRecommendationJourney,
              movieStore.currentGroupId == Self.groupA, backlog.count == 2,
              let added = backlog.first(where: { $0.tmdbId == 951_001 }),
              added.id != Self.backlogID, added.id != alternative,
              backlog.contains(where: { $0.id == alternative }),
              backlog.allSatisfy({ $0.groupId == Self.groupA && $0.watchedDate == nil }),
              !movieStore.movies.contains(where: { $0.id == added.id || $0.tmdbId == 951_001 })
        else { throw MovieNightPlanningError.conflict }
        let saved = try movieStore.persistence.loadBacklogMoviesStrict(groupId: Self.groupA)
        guard saved.count == 2, saved.contains(where: { $0.id == alternative && $0.tmdbId == nil }),
              saved.contains(where: { $0.id == added.id && $0.tmdbId == added.tmdbId && $0.groupId == Self.groupA })
        else { throw MovieNightPlanningError.storage }
        return added.id
    }

    private func prepareFilmPoll(firstMovieID: UUID, applyFilm: Bool) async throws {
        let data = AppShellUITestAcceptanceData.self
        let now = AppShellUITestClubData.now
        let event = try acceptanceEvent()
        let candidates = MovieNightFilmPollCandidates(groupID: Self.groupA,
            backlogMovies: movieStore.backlogMovies, watchedMovies: movieStore.movies)
        let options = try candidates.options(selectedMovieIDs: [firstMovieID, data.alternativeID],
            optionIDsByMovieID: [firstMovieID: data.filmOptionID, data.alternativeID: data.id(22)])
        let create = try MovieNightPollCommand.createFilmPoll(event: event, creatorID: Self.members[0].id,
            title: "Gemeinsame Filmwahl", options: options, pollID: data.filmPollID,
            contentRevision: data.id(23), operationID: data.id(24), now: now)
        try requireAcceptance(await movieNightStore.performPoll(create, authority: acceptanceAuthority(), now: now),
            operationID: create.id)
        guard let poll = movieNightStore.pollsByGroup[Self.groupA]?.first(where: { $0.id == data.filmPollID }) else {
            throw MovieNightPollError.conflict
        }
        for (index, member) in Self.members.enumerated() {
            userStore.selectedUser = member
            let answer = try MovieNightPollCommand.approveFilms(poll: poll, baseline: nil, memberID: member.id,
                favoriteOptionIDs: [data.filmOptionID], operationID: data.id(130 + index), now: now)
            try requireAcceptance(await movieNightStore.performPoll(answer, authority: acceptanceAuthority(), now: now),
                operationID: answer.id)
        }
        userStore.selectedUser = Self.members[0]
        guard applyFilm else { return }
        let plan = try MovieNightPollFinalizationPlan(baseline: poll, selectedOptionID: data.filmOptionID,
            actorID: Self.members[0].id, actorName: Self.members[0].name, memberIDs: Set(Self.members.map(\.id)),
            ballots: (movieNightStore.pollBallotsByGroup[Self.groupA] ?? []).filter { $0.pollID == poll.id }, candidates: candidates,
            event: try acceptanceEvent(), method: .leader, operationID: data.id(25), now: now)
        try requireAcceptance(await movieNightStore.finalizePoll(plan, authority: acceptanceAuthority(), now: now),
            operationID: plan.operationID)
    }
}
#endif
