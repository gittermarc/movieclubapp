import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct FilmPollApplicationStoreTests {
    @Test func claimedLeaseCannotRegainRightsWhenConflictTargetReturnsToOriginalBytes() async throws {
        try await withPlanningFixture { f in
            let poll = try await FilmPollTestSupport.seed(f)
            let plan = try FilmFinalizationTestSupport.plan(poll, fixture: f, optionIndex: 1)
            _ = try await FilmFinalizationTestSupport.intent(plan, fixture: f)
            let claimed = try await FilmFinalizationTestSupport.claim(plan, fixture: f)
            f.nights.publishFinalization(claimed)
            let conflict = try MovieNightEventChange(baseline: f.event,
                proposedStart: f.event.proposedStart.addingTimeInterval(3600),
                requestedAt: PollTestSupport.now).apply(to: f.event, actorID: f.member.id)
            f.nights.eventsByGroup[f.group] = [conflict]
            let authority = f.planningAuthority()
            let lease = try authority.bindFinalization(plan)
            #expect(!lease.isRetired)
            f.nights.eventsByGroup[f.group] = [f.event]
            #expect(lease.isRetired)
            f.nights.eventsByGroup[f.group] = [conflict]
            #expect(lease.isRetired)
        }
    }

    @Test func repeatedConfirmationAndRestartUseOneOriginalEventAndStableFilm() async throws {
        try await withPlanningFixture { f in
            let poll = try await FilmPollTestSupport.seed(f)
            let plan = try FilmFinalizationTestSupport.plan(poll, fixture: f, optionIndex: 1)
            let movies = f.movies.movies
            let backlog = f.movies.backlogMovies
            let first = await f.nights.finalizePoll(plan, authority: f.planningAuthority(),
                now: PollTestSupport.now)
            #expect(first == .confirmed(plan.operationID))
            let second = await f.nights.finalizePoll(plan, authority: f.planningAuthority(),
                now: PollTestSupport.now)
            #expect(second == .confirmed(plan.operationID))
            await f.restart()
            let restarted = await f.nights.finalizePoll(plan, authority: f.planningAuthority(),
                now: PollTestSupport.now)
            #expect(restarted == .confirmed(plan.operationID))
            let saved = try await f.local.loadConfirmed()
            #expect(saved.eventsByGroup[f.group]?.count == 1)
            #expect(saved.eventsByGroup[f.group]?.first?.id == f.event.id)
            #expect(saved.eventsByGroup[f.group]?.first?.suggestedMovie == plan.filmDecision?.selectedMovie)
            #expect(saved.pollFinalizations.count == 1)
            #expect(saved.pollFinalizations.first?.phase == .resolved)
            #expect(f.movies.movies == movies)
            #expect(f.movies.backlogMovies == backlog)
        }
    }

    @Test func doubleTapWhilePermissionAdmissionWaitsCannotStartAnotherClaim() async throws {
        try await withPlanningFixture { f in
            let poll = try await FilmPollTestSupport.seed(f)
            let plan = try FilmFinalizationTestSupport.plan(poll, fixture: f, optionIndex: 1)
            let gate = SnapshotBuildTestGate()
            f.control.accessGate = gate
            let task = Task {
                await f.nights.finalizePoll(plan, authority: f.planningAuthority(), now: PollTestSupport.now)
            }
            try await dataSafetyEventually("Film decision waits on isolated permission gate") { gate.isHolding }
            let other = await f.nights.finalizePoll(plan, authority: f.planningAuthority(), now: PollTestSupport.now)
            if case .conflict = other {} else { Issue.record("Double tap must not acquire the same poll twice") }
            gate.release()
            let result = await task.value
            #expect(result == .confirmed(plan.operationID))
            let saved = try await f.local.loadConfirmed()
            #expect(saved.pollFinalizations.count == 1)
            #expect(saved.eventsByGroup[f.group]?.count == 1)
        }
    }

    @Test func groupAndProfileRoundTripsInvalidateDelayedFilmDecision() async throws {
        for profile in [false, true] {
            try await withPlanningFixture { f in
                let poll = try await FilmPollTestSupport.seed(f)
                let plan = try FilmFinalizationTestSupport.plan(poll, fixture: f, optionIndex: 1)
                let authority = f.planningAuthority()
                let gate = SnapshotBuildTestGate()
                f.control.accessGate = gate
                let task = Task {
                    await f.nights.finalizePoll(plan, authority: authority, now: PollTestSupport.now)
                }
                try await dataSafetyEventually("Film decision holds its original activation") { gate.isHolding }
                if profile {
                    f.users.selectedUser = f.namesake
                    f.users.selectedUser = f.member
                } else {
                    f.activate("completion-other")
                    f.activate(f.group)
                }
                gate.release()
                let result = await task.value
                #expect(result == .invalidContext)
                #expect(!authority.isCurrent)
                let saved = try await f.local.loadConfirmed()
                #expect(saved.eventsByGroup[f.group] == [f.event])
            }
        }
    }

    @Test func changedVotesOrMissingSelectedMovieInvalidateAnUnclaimedConfirmation() async throws {
        for loseMovie in [false, true] {
            try await withPlanningFixture { f in
                let poll = try await FilmPollTestSupport.seed(f)
                let plan = try FilmFinalizationTestSupport.plan(poll, fixture: f, optionIndex: 1)
                let options = try poll.filmContent().options
                if loseMovie {
                    let selected = try #require(plan.filmDecision?.selectedMovie.movieId)
                    f.movies.backlogMovies.removeAll { $0.id == selected }
                    f.persistence.flushPendingWritesForTesting()
                } else {
                    try await FilmFinalizationTestSupport.vote(poll, fixture: f, options: [options[0].id])
                }
                let result = await f.nights.finalizePoll(plan, authority: f.planningAuthority(), now: PollTestSupport.now)
                if case .conflict = result {} else { Issue.record("Fresh votes and candidate eligibility must be rechecked") }
                let saved = try await f.local.loadConfirmed()
                #expect(saved.eventsByGroup[f.group] == [f.event])
                let current = try #require(saved.pollsByGroup[f.group]?.first)
                let status = try current.status()
                #expect(status == .open)
            }
        }
    }
}
