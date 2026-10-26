import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct FilmPollApplicationPersistenceTests {
    @Test func eventPatchPreservesAttendanceExplicitScheduleNotesMoviesRatingsAndPresets() async throws {
        try await withPlanningFixture { f in
            var established = f.event
            established.status = .scheduled
            established.schedulingPayload = try MovieNightPlanningPayload(MovieNightSchedulingState(
                kind: .established, term: established.termIdentity(), operationID: UUID(),
                memberID: f.member.id, memberName: f.member.name, changedAt: PollTestSupport.now))
            let accepted = try PlanningTestSupport.bound(.accepted, event: established)
            var initial = try await f.local.loadConfirmed()
            initial.eventsByGroup[f.group] = [established]
            initial.responsesByGroup[f.group] = [accepted]
            try await f.local.writeVerified(initial)
            f.nights.eventsByGroup = initial.eventsByGroup
            f.nights.responsesByGroup = initial.responsesByGroup
            let poll = try await FilmPollTestSupport.seed(f)
            let plan = try FilmFinalizationTestSupport.plan(poll, fixture: f, optionIndex: 1)
            let moviesBefore = f.movies.movies
            let backlogBefore = f.movies.backlogMovies
            let before = try await f.local.loadConfirmed()
            _ = try await FilmFinalizationTestSupport.intent(plan, fixture: f)
            _ = try await FilmFinalizationTestSupport.claim(plan, fixture: f)
            var withNote = try await f.local.loadConfirmed()
            let noteChange = MovieNightEventChange(baseline: established,
                note: .set("Zwischenzeitlich bestätigte Notiz"), requestedAt: PollTestSupport.now)
            let newerNote = try noteChange.apply(to: established, actorID: f.member.id)
            withNote.eventsByGroup[f.group] = [newerNote]
            try await f.local.writeVerified(withNote)
            let applied = try await f.local.commitFinalizationEvent(plan, cloudPending: false,
                permit: MovieNightCompletionPermit())
            let event = try #require(applied.snapshot.eventsByGroup[f.group]?.first)
            #expect(event.id == established.id)
            #expect(event.suggestedMovie == plan.filmDecision?.selectedMovie)
            #expect(event.note == newerNote.note)
            #expect(event.proposedStart == established.proposedStart)
            #expect(event.schedulingPayload == established.schedulingPayload)
            #expect(event.hasExplicitScheduling)
            #expect(applied.snapshot.responsesByGroup == before.responsesByGroup)
            #expect(applied.snapshot.pollBallotsByGroup == before.pollBallotsByGroup)
            #expect(applied.snapshot.presetsByGroup == before.presetsByGroup)
            #expect(f.movies.movies == moviesBefore)
            #expect(f.movies.backlogMovies == backlogBefore)
            let unknownDatesBefore = moviesBefore.map(\.watchedDate) + backlogBefore.map(\.watchedDate)
            let unknownDatesAfter = f.movies.movies.map(\.watchedDate) + f.movies.backlogMovies.map(\.watchedDate)
            #expect(unknownDatesAfter == unknownDatesBefore)
            let restarted = MovieNightLocalPersistence(baseDirectory:
                f.resources.rootURL.appendingPathComponent("nights"))
            let repeated = try await restarted.commitFinalizationEvent(plan, cloudPending: false,
                permit: MovieNightCompletionPermit())
            #expect(repeated.snapshot.eventsByGroup[f.group] == [event])
            #expect(repeated.snapshot.pollFinalizations.count == 1)
            let resolved = try plan.resolvedPoll(deliveryAttemptID: nil)
            let finished = try await restarted.finishFinalization(plan, poll: resolved,
                permit: MovieNightCompletionPermit())
            #expect(finished.record.phase == .resolved)
            #expect(finished.snapshot.eventsByGroup[f.group] == [event])
        }
    }

    @Test func laterManualFilmChangeRetainsProofAndOldReplayCannotRestoreWinner() async throws {
        try await withPlanningFixture { f in
            let poll = try await FilmPollTestSupport.seed(f)
            let plan = try FilmFinalizationTestSupport.plan(poll, fixture: f, optionIndex: 1)
            _ = try await FilmFinalizationTestSupport.intent(plan, fixture: f)
            _ = try await FilmFinalizationTestSupport.claim(plan, fixture: f)
            let applied = try await f.local.commitFinalizationEvent(plan, cloudPending: false,
                permit: MovieNightCompletionPermit())
            let event = try #require(applied.snapshot.eventsByGroup[f.group]?.first)
            let change = MovieNightEventChange(baseline: event,
                suggestedMovie: .set(MovieNightMovieRef(movie: f.backlog)),
                requestedAt: PollTestSupport.now.addingTimeInterval(30))
            let manual = try change.apply(to: event, actorID: f.member.id)
            let proof = try plan.hasAppliedProof(manual)
            #expect(proof)
            var saved = try await f.local.loadConfirmed()
            saved.eventsByGroup[f.group] = [manual]
            try await f.local.writeVerified(saved)
            let restarted = MovieNightLocalPersistence(baseDirectory:
                f.resources.rootURL.appendingPathComponent("nights"))
            let repeated = try await restarted.commitFinalizationEvent(plan, cloudPending: false,
                permit: MovieNightCompletionPermit())
            #expect(repeated.snapshot.eventsByGroup[f.group] == [manual])
            let resolved = try plan.resolvedPoll(deliveryAttemptID: nil)
            let finished = try await restarted.finishFinalization(plan, poll: resolved,
                permit: MovieNightCompletionPermit())
            #expect(finished.record.plan.filmDecision?.selectedMovie == plan.filmDecision?.selectedMovie)
            #expect(finished.snapshot.eventsByGroup[f.group] == [manual])
            #expect(finished.record.phase == .resolved)
        }
    }

    @Test func changedTermMovieCancellationCompletionAndMissingTargetPauseBoundResult() async throws {
        for modification in 0..<5 {
            try await withPlanningFixture { f in
                let poll = try await FilmPollTestSupport.seed(f)
                let plan = try FilmFinalizationTestSupport.plan(poll, fixture: f, optionIndex: 1)
                _ = try await FilmFinalizationTestSupport.intent(plan, fixture: f)
                _ = try await FilmFinalizationTestSupport.claim(plan, fixture: f)
                var changed = f.event
                if modification == 0 { changed.proposedStart = changed.proposedStart.addingTimeInterval(3600) }
                if modification == 1 { changed.suggestedMovie = nil }
                if modification == 2 { changed.status = .cancelled }
                if modification == 3 {
                    changed.completionPayload = .init(cloudString:
                        "{\"schemaVersion\":987,\"opaqueCompletion\":true}")
                }
                var saved = try await f.local.loadConfirmed()
                saved.eventsByGroup[f.group] = modification == 4 ? [] : [changed]
                try await f.local.writeVerified(saved)
                await #expect(throws: (any Error).self) {
                    _ = try await f.local.commitFinalizationEvent(plan, cloudPending: false,
                        permit: MovieNightCompletionPermit())
                }
                let after = try await f.local.loadConfirmed()
                #expect(after.eventsByGroup == saved.eventsByGroup)
                #expect(after.pollFinalizations.first?.phase == .claimed)
                #expect(after.pollFinalizations.first?.plan == plan)
                #expect(after.pollsByGroup[f.group]?.first?.id == poll.id)
            }
        }
    }

    @Test func eachReadBackFailureResumesTheSameChosenFilmAndOperation() async throws {
        try await withPlanningFixture { f in
            let poll = try await FilmPollTestSupport.seed(f)
            let plan = try FilmFinalizationTestSupport.plan(poll, fixture: f, optionIndex: 1)
            f.files.failWrite("movieNights.json", readBack: true)
            await #expect(throws: CompletionWorkflowFaultAccess.Fault.readBack) {
                _ = try await FilmFinalizationTestSupport.intent(plan, fixture: f)
            }
            _ = try await FilmFinalizationTestSupport.intent(plan, fixture: f)
            f.files.failWrite("movieNights.json", readBack: true)
            await #expect(throws: CompletionWorkflowFaultAccess.Fault.readBack) {
                _ = try await FilmFinalizationTestSupport.claim(plan, fixture: f)
            }
            _ = try await FilmFinalizationTestSupport.claim(plan, fixture: f)
            f.files.failWrite("movieNights.json", readBack: true)
            await #expect(throws: CompletionWorkflowFaultAccess.Fault.readBack) {
                _ = try await f.local.commitFinalizationEvent(plan, cloudPending: false,
                    permit: MovieNightCompletionPermit())
            }
            _ = try await f.local.commitFinalizationEvent(plan, cloudPending: false,
                permit: MovieNightCompletionPermit())
            let resolved = try plan.resolvedPoll(deliveryAttemptID: nil)
            f.files.failWrite("movieNights.json", readBack: true)
            await #expect(throws: CompletionWorkflowFaultAccess.Fault.readBack) {
                _ = try await f.local.finishFinalization(plan, poll: resolved,
                    permit: MovieNightCompletionPermit())
            }
            let repeated = try await f.local.finishFinalization(plan, poll: resolved,
                permit: MovieNightCompletionPermit())
            #expect(repeated.record.phase == .resolved)
            #expect(repeated.record.plan == plan)
            #expect(repeated.snapshot.pollFinalizations.count == 1)
            #expect(repeated.snapshot.eventsByGroup[f.group]?.count == 1)
            #expect(repeated.snapshot.eventsByGroup[f.group]?.first?.suggestedMovie == plan.filmDecision?.selectedMovie)
        }
    }
}
