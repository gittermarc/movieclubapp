import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct AcceptancePlanningJourneyTests {
    @Test func pollsReschedulingCompletionAndRatingShareTheSameDurableIdentities() async throws {
        let f = try AcceptanceJourneyFixture(includeAlternative: true)
        do {
            await f.ready()
            let datePlan = try await f.createAndAdoptDatePoll()
            let resultID = datePlan.resultEvent.id
            let repeatDate = await f.nights.finalizePoll(datePlan, authority: f.authority(), now: f.now)
            #expect(repeatDate == .confirmed(datePlan.operationID))
            var disk = try await f.local.loadConfirmed()
            #expect(disk.pollFinalizations.count == 1)
            #expect(disk.eventsByGroup[f.group]?.map(\.id) == [resultID])
            #expect(disk.responsesByGroup[f.group]?.isEmpty ?? true)
            await f.restart()
            let restartedDate = await f.nights.finalizePoll(datePlan, authority: f.authority(), now: f.now)
            #expect(restartedDate == .confirmed(datePlan.operationID))
            let adopted = try f.event(resultID)
            #expect(adopted.hasExplicitScheduling)
            #expect(adopted.suggestedMovie == nil)
            for user in [f.member, f.namesake] { try await f.answer(adopted, as: user, decision: .accepted) }
            let originalAnswers = f.nights.responsesByGroup[f.group] ?? []
            f.users.selectedUser = f.member
            let shift = MovieNightEventChange(baseline: adopted,
                proposedStart: adopted.proposedStart.addingTimeInterval(3_600), requestedAt: f.now)
            let shifted = await f.nights.apply(shift, authority: f.authority())
            #expect(shifted == .confirmed(shift.operationID))
            let moved = try f.event(resultID)
            #expect(moved.id == adopted.id && moved.proposedStart != adopted.proposedStart)
            #expect(!moved.hasExplicitScheduling)
            #expect(f.nights.responsesByGroup[f.group] == originalAnswers)
            #expect(originalAnswers.allSatisfy {
                MovieNightEffectiveResponses.project(event: moved, response: $0).validity == .needsAnswer
            })
            #expect(f.homeSnapshot().nextMovieNight?.ownResponse == .needsAnswer)
            try await f.answer(moved, as: f.member, decision: .accepted)
            try await f.answer(moved, as: f.namesake, decision: .declined)
            f.users.selectedUser = f.member
            #expect(f.homeSnapshot().nextMovieNight?.effectiveStatus == .open)
            let establish = MovieNightEventChange(baseline: moved, scheduling: .establish, requestedAt: f.now)
            let established = await f.nights.establish(establish, authority: f.authority())
            #expect(established == .confirmed(establish.operationID))
            let establishedAgain = await f.nights.establish(establish, authority: f.authority())
            #expect(establishedAgain == .confirmed(establish.operationID))
            let scheduled = try f.event(resultID)
            #expect(scheduled.hasExplicitScheduling)
            let filmPlan = try await f.createAndAdoptFilmPoll(event: scheduled)
            #expect(filmPlan.resultEvent.id == resultID)
            #expect(filmPlan.filmDecision?.selectedMovie.movieId == f.backlog.id)
            let repeatedFilm = await f.nights.finalizePoll(filmPlan, authority: f.authority(), now: f.now)
            #expect(repeatedFilm == .confirmed(filmPlan.operationID))
            await f.restart()
            let reloadedFilm = await f.nights.finalizePoll(filmPlan, authority: f.authority(), now: f.now)
            #expect(reloadedFilm == .confirmed(filmPlan.operationID))
            disk = try await f.local.loadConfirmed()
            #expect(Set(disk.pollFinalizations.map(\.id)) == Set([datePlan.operationID, filmPlan.operationID]))
            #expect(disk.eventsByGroup[f.group]?.count == 1)
            #expect(disk.pollBallotsByGroup[f.group]?.count == 4)
            let selected = try f.event(resultID)
            #expect(selected.suggestedMovie?.movieId == f.backlog.id)
            #expect(try selected.termIdentity() == scheduled.termIdentity())
            f.now = selected.proposedStart.addingTimeInterval(60)
            let home = f.homeSnapshot()
            #expect(home.nextMovieNight?.event.id == resultID)
            #expect(home.nextMovieNight?.timing.hasReachedStart == true)
            let request = try f.request(event: selected)
            let completed = await f.coordinator.complete(request)
            #expect(completed.isLocallyComplete)
            let repeatedCompletion = await f.coordinator.complete(request)
            #expect(repeatedCompletion.isLocallyComplete)
            let finished = try f.event(resultID)
            #expect(finished.completion?.completionID == request.intent.completion.completionID)
            #expect(finished.completion?.actualMovie?.movieId == f.backlog.id)
            #expect(f.homeSnapshot().nextMovieNight == nil)
            #expect(f.movies.movies.filter { $0.id == f.backlog.id }.count == 1)
            #expect(!f.movies.backlogMovies.contains { $0.id == f.backlog.id })
            let storedMovies = try f.persistence.loadMoviesStrict(groupId: f.group)
            let storedBacklog = try f.persistence.loadBacklogMoviesStrict(groupId: f.group)
            #expect(storedMovies.filter { $0.id == f.backlog.id }.count == 1)
            #expect(storedBacklog.map(\.id) == [f.alternative.id])
            let transferred = try #require(storedMovies.first { $0.id == f.backlog.id })
            #expect(transferred.addedById == f.namesake.id)
            #expect(transferred.watchedDate == request.intent.completion.watchedDate)
            try await AcceptanceJourneyRatingCheck.saveAndContinue(f, event: finished)
            await f.restart()
            let reloaded = try f.event(resultID)
            #expect(reloaded.completion == finished.completion)
            #expect(f.movies.movies.first { $0.id == f.backlog.id }?.ratings.first?.averageStars == nil)
            #expect(f.movies.movies.first { $0.id == f.backlog.id }?.ratings.first?.comment == "Ein vollständiger Textbeitrag")
            #expect(f.movies.movies.first { $0.id == f.watched.id }?.watchedDate == nil)
            await f.cleanup()
        } catch {
            await f.cleanup()
            throw error
        }
    }
}
