import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct FilmPollReapplicationPersistenceTests {
    @Test func stagedAuthorizationSurvivesRestartAndAnOldAckCannotClearNewWork() async throws {
        try await withPlanningFixture { f in
            let poll = try await FilmPollTestSupport.seed(f)
            let plan = try FilmFinalizationTestSupport.plan(poll, fixture: f, optionIndex: 1)
            _ = try await FilmFinalizationTestSupport.intent(plan, fixture: f)
            _ = try await FilmFinalizationTestSupport.claim(plan, fixture: f)
            let moved = try move(f.event, by: 3600)
            var snapshot = try await f.local.loadConfirmed()
            snapshot.eventsByGroup[f.group] = [moved]
            try await f.local.writeVerified(snapshot)
            let first = MovieNightFilmPollApplication(eventBaseline: moved,
                authorizedAt: PollTestSupport.now, actorID: f.member.id)
            f.files.failWrite("movieNights.json", readBack: true)
            await #expect(throws: CompletionWorkflowFaultAccess.Fault.readBack) {
                _ = try await f.local.stageFilmApplication(plan, application: first,
                    permit: MovieNightCompletionPermit())
            }
            let restarted = MovieNightLocalPersistence(baseDirectory:
                f.resources.rootURL.appendingPathComponent("nights"))
            let pending = try await restarted.loadConfirmed()
            #expect(pending.pollFinalizations.first?.pendingFilmApplication == first)
            #expect(pending.pollFinalizations.first?.plan == plan)
            let firstAck = try plan.applicationPoll(filmApplications: [first], deliveryAttemptID: nil)
            let accepted = try await restarted.authorizeFilmApplication(plan, poll: firstAck,
                permit: MovieNightCompletionPermit())
            #expect(accepted.record.pendingFilmApplication == nil)
            let movedAgain = try move(moved, by: 3600)
            var newer = try await restarted.loadConfirmed()
            newer.eventsByGroup[f.group] = [movedAgain]
            try await restarted.writeVerified(newer)
            let second = MovieNightFilmPollApplication(eventBaseline: movedAgain,
                authorizedAt: PollTestSupport.now.addingTimeInterval(1), actorID: f.member.id)
            _ = try await restarted.stageFilmApplication(plan, application: second,
                permit: MovieNightCompletionPermit())
            await #expect(throws: MovieNightPollError.conflict) {
                _ = try await restarted.authorizeFilmApplication(plan, poll: firstAck,
                    permit: MovieNightCompletionPermit())
            }
            let afterOldAck = try await restarted.loadConfirmed()
            #expect(afterOldAck.pollFinalizations.first?.pendingFilmApplication == second)
            let secondAck = try plan.applicationPoll(filmApplications: [first, second], deliveryAttemptID: nil)
            _ = try await restarted.authorizeFilmApplication(plan, poll: secondAck,
                permit: MovieNightCompletionPermit())
            let applied = try await restarted.commitFinalizationEvent(plan, cloudPending: false,
                permit: MovieNightCompletionPermit())
            #expect(applied.snapshot.eventsByGroup[f.group]?.first?.proposedStart == movedAgain.proposedStart)
            #expect(applied.snapshot.eventsByGroup[f.group]?.first?.suggestedMovie == plan.filmDecision?.selectedMovie)
            #expect(applied.record.plan == plan)
            #expect(applied.record.pendingFilmApplication == nil)
            #expect(applied.snapshot.eventsByGroup[f.group]?.count == 1)
        }
    }

    @Test func everyExplicitAuthorizationStillRejectsAnotherChangedBaseline() async throws {
        try await withPlanningFixture { f in
            let poll = try await FilmPollTestSupport.seed(f)
            let plan = try FilmFinalizationTestSupport.plan(poll, fixture: f, optionIndex: 1)
            _ = try await FilmFinalizationTestSupport.intent(plan, fixture: f)
            _ = try await FilmFinalizationTestSupport.claim(plan, fixture: f)
            let moved = try move(f.event, by: 3600)
            var snapshot = try await f.local.loadConfirmed()
            snapshot.eventsByGroup[f.group] = [moved]
            try await f.local.writeVerified(snapshot)
            let application = MovieNightFilmPollApplication(eventBaseline: moved,
                authorizedAt: PollTestSupport.now, actorID: f.member.id)
            _ = try await f.local.stageFilmApplication(plan, application: application,
                permit: MovieNightCompletionPermit())
            let authorized = try plan.applicationPoll(filmApplications: [application], deliveryAttemptID: nil)
            _ = try await f.local.authorizeFilmApplication(plan, poll: authorized,
                permit: MovieNightCompletionPermit())
            var changedAgain = try await f.local.loadConfirmed()
            changedAgain.eventsByGroup[f.group] = [try move(moved, by: 60)]
            try await f.local.writeVerified(changedAgain)
            await #expect(throws: MovieNightPollError.conflict) {
                _ = try await f.local.commitFinalizationEvent(plan, cloudPending: false,
                    permit: MovieNightCompletionPermit())
            }
            let saved = try await f.local.loadConfirmed()
            #expect(saved.eventsByGroup == changedAgain.eventsByGroup)
            #expect(saved.pollFinalizations.first?.phase == .claimed)
            #expect(saved.pollFinalizations.first?.plan.selectedOptionID == plan.selectedOptionID)
        }
    }

    private func move(_ event: MovieNightEvent, by interval: TimeInterval) throws -> MovieNightEvent {
        try MovieNightEventChange(baseline: event,
            proposedStart: event.proposedStart.addingTimeInterval(interval),
            requestedAt: PollTestSupport.now).apply(to: event, actorID: event.proposerUserId)
    }
}
