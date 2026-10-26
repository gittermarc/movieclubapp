import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct FilmPollReapplicationSurfaceTests {
    @Test func explicitlyReviewedTargetReusesTheBoundFilmAndExistingEvent() async throws {
        try await withPlanningFixture { f in
            let poll = try await FilmPollTestSupport.seed(f)
            let plan = try FilmFinalizationTestSupport.plan(poll, fixture: f, optionIndex: 1)
            _ = try await FilmFinalizationTestSupport.intent(plan, fixture: f)
            let claimed = try await FilmFinalizationTestSupport.claim(plan, fixture: f)
            f.nights.publishFinalization(claimed)
            let moved = try MovieNightEventChange(baseline: f.event,
                proposedStart: f.event.proposedStart.addingTimeInterval(3600),
                requestedAt: PollTestSupport.now).apply(to: f.event, actorID: f.member.id)
            var current = try await f.local.loadConfirmed()
            current.eventsByGroup[f.group] = [moved]
            try await f.local.writeVerified(current)
            f.nights.eventsByGroup = current.eventsByGroup
            let boundPoll = try #require(f.nights.pollsByGroup[f.group]?.first)
            let model = FilmFinalizationTestSupport.model(boundPoll, fixture: f)
            #expect(model.submission == plan)
            #expect(model.selectedMovie == plan.filmDecision?.selectedMovie)
            #expect(!model.canSpin)
            #expect(model.prepareReapplication())
            let prepared = try await f.local.loadConfirmed()
            #expect(prepared.eventsByGroup[f.group] == [moved])
            #expect(prepared.pollFinalizations.first?.pendingFilmApplication == nil)
            await model.reapply()
            #expect(model.outcome == .confirmed(plan.operationID))
            let saved = try await f.local.loadConfirmed()
            #expect(saved.eventsByGroup[f.group]?.count == 1)
            #expect(saved.eventsByGroup[f.group]?.first?.id == f.event.id)
            #expect(saved.eventsByGroup[f.group]?.first?.proposedStart == moved.proposedStart)
            #expect(saved.eventsByGroup[f.group]?.first?.suggestedMovie == plan.filmDecision?.selectedMovie)
            #expect(saved.pollFinalizations.first?.plan == plan)
            let historical = try saved.pollsByGroup[f.group]?.first?.finalizationPlan()
            #expect(historical == plan)
            let applications = try saved.pollsByGroup[f.group]?.first?.filmApplications()
            #expect(applications?.count == 1)
            #expect(applications?.first?.eventBaseline == moved)
        }
    }

    @Test func anotherChangeAfterReapplicationReviewRequiresNewExplicitAdmission() async throws {
        try await withPlanningFixture { f in
            let poll = try await FilmPollTestSupport.seed(f)
            let plan = try FilmFinalizationTestSupport.plan(poll, fixture: f, optionIndex: 1)
            _ = try await FilmFinalizationTestSupport.intent(plan, fixture: f)
            let claimed = try await FilmFinalizationTestSupport.claim(plan, fixture: f)
            f.nights.publishFinalization(claimed)
            let moved = try MovieNightEventChange(baseline: f.event,
                proposedStart: f.event.proposedStart.addingTimeInterval(3600),
                requestedAt: PollTestSupport.now).apply(to: f.event, actorID: f.member.id)
            var current = try await f.local.loadConfirmed()
            current.eventsByGroup[f.group] = [moved]
            try await f.local.writeVerified(current)
            f.nights.eventsByGroup = current.eventsByGroup
            let boundPoll = try #require(f.nights.pollsByGroup[f.group]?.first)
            let model = FilmFinalizationTestSupport.model(boundPoll, fixture: f)
            #expect(model.prepareReapplication())
            let movedAgain = try MovieNightEventChange(baseline: moved,
                proposedStart: moved.proposedStart.addingTimeInterval(600),
                requestedAt: PollTestSupport.now).apply(to: moved, actorID: f.member.id)
            current.eventsByGroup[f.group] = [movedAgain]
            try await f.local.writeVerified(current)
            f.nights.eventsByGroup = current.eventsByGroup
            await model.reapply()
            if case .conflict? = model.outcome {} else { Issue.record("Reapplication must compare its expressly reviewed baseline") }
            let saved = try await f.local.loadConfirmed()
            #expect(saved.eventsByGroup[f.group] == [movedAgain])
            #expect(saved.pollFinalizations.first?.phase == .claimed)
            #expect(saved.pollFinalizations.first?.plan == plan)
            #expect(saved.pollFinalizations.first?.pendingFilmApplication == nil)
        }
    }
}
