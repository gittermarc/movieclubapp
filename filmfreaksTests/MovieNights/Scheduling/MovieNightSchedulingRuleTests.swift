import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightSchedulingRuleTests {
    @Test func fourAcceptancesAndADeclineCanBeEstablishedWithoutAssigningAnyAnswer() throws {
        let event = CompletionTestData.event(status: .open)
        let declinedID = UUID(uuidString: "00000000-0000-4000-8000-000000000005")!
        let responses = try SchedulingTestSupport.responses(event, declined: [declinedID])
        let previousStatus = SchedulingTestSupport.status(event, responses: responses)
        #expect(previousStatus == .open)
        let established = try SchedulingTestSupport.establish(event)
        #expect(established.status == .scheduled)
        #expect(established.hasExplicitScheduling)
        let initialCounts = MovieNightEffectiveResponses.counts(event: established,
            responses: responses, members: SchedulingTestSupport.members)
        #expect(initialCounts.accepted == 4)
        #expect(initialCounts.declined == 1)
        #expect(initialCounts.open == 0)
        let status = SchedulingTestSupport.status(established, responses: responses)
        #expect(status == .scheduled)
        var laterResponses = responses
        laterResponses.removeAll { $0.userId == event.proposerUserId }
        laterResponses.append(try PlanningTestSupport.bound(.declined, event: established))
        let laterCounts = MovieNightEffectiveResponses.counts(event: established,
            responses: laterResponses, members: SchedulingTestSupport.members)
        #expect(laterCounts.accepted == 3)
        #expect(laterCounts.declined == 2)
        let laterStatus = SchedulingTestSupport.status(established, responses: laterResponses)
        #expect(laterStatus == .scheduled)
        #expect(responses.count == 5)
    }

    @Test func automaticPlanningNeedsEveryCurrentMemberAndNeverAnEmptyMembership() throws {
        let event = CompletionTestData.event(status: .scheduled)
        let responses = try SchedulingTestSupport.responses(event)
        let unanimous = SchedulingTestSupport.status(event, responses: responses)
        let empty = SchedulingTestSupport.status(event, responses: responses, members: [])
        var expanded = SchedulingTestSupport.members
        expanded.insert(UUID())
        let newMember = SchedulingTestSupport.status(event, responses: responses, members: expanded)
        #expect(unanimous == .scheduled)
        #expect(empty == .open)
        #expect(newMember == .open)
        #expect(event.schedulingPayload == nil)
        let established = try SchedulingTestSupport.establish(event)
        let explicitWithNewMember = SchedulingTestSupport.status(established, responses: responses, members: expanded)
        let explicitWithoutMembers = SchedulingTestSupport.status(established, responses: [], members: [])
        #expect(explicitWithNewMember == .scheduled)
        #expect(explicitWithoutMembers == .scheduled)
    }

    @Test(arguments: [false, true])
    func explicitReleaseUsesAutomaticPlanningWithoutRewritingParticipation(unanimous: Bool) throws {
        let event = CompletionTestData.event(status: .open)
        let responses = try SchedulingTestSupport.responses(event,
            declined: unanimous ? [] : [event.proposerUserId])
        let established = try SchedulingTestSupport.establish(event)
        let counts = MovieNightEffectiveResponses.counts(event: established,
            responses: responses, members: SchedulingTestSupport.members)
        let automatic = MovieNightEffectiveResponses.automaticStatus(accepted: counts.accepted,
            members: SchedulingTestSupport.members.count)
        let released = try SchedulingTestSupport.command(established, action: .release(automaticStatus: automatic))
            .apply(to: established, actorID: event.proposerUserId)
        #expect(!released.hasExplicitScheduling)
        #expect(released.schedulingPayload != nil)
        #expect(released.status == automatic)
        let effective = SchedulingTestSupport.status(released, responses: responses)
        #expect(effective == automatic)
        let retainedCounts = MovieNightEffectiveResponses.counts(event: released,
            responses: responses, members: SchedulingTestSupport.members)
        #expect(retainedCounts == counts)
    }

    @Test func informationEditsPreserveFactButMovingAndReturningNeverReviveItOrAnswers() throws {
        let event = CompletionTestData.event(status: .open)
        let responses = try SchedulingTestSupport.responses(event)
        let established = try SchedulingTestSupport.establish(event)
        let movie = MovieNightMovieRef(movieId: UUID(), title: "Neuer Film", year: "2026", posterPath: nil, tmdbId: nil)
        let changed = try MovieNightEventChange(baseline: established, note: .set("Im Kino"), suggestedMovie: .set(movie))
            .apply(to: established, actorID: event.proposerUserId)
        #expect(changed.schedulingPayload == established.schedulingPayload)
        #expect(changed.hasExplicitScheduling)
        let changedCounts = MovieNightEffectiveResponses.counts(event: changed,
            responses: responses, members: SchedulingTestSupport.members)
        #expect(changedCounts.accepted == 5)
        let moved = try MovieNightEventChange(baseline: changed,
            proposedStart: event.proposedStart.addingTimeInterval(86_400))
            .apply(to: changed, actorID: event.proposerUserId)
        let returned = try MovieNightEventChange(baseline: moved, proposedStart: event.proposedStart)
            .apply(to: moved, actorID: event.proposerUserId)
        for candidate in [moved, returned] {
            #expect(!candidate.hasExplicitScheduling)
            #expect(candidate.status == .open)
            let status = SchedulingTestSupport.status(candidate, responses: responses)
            #expect(status == .open)
            let counts = MovieNightEffectiveResponses.counts(event: candidate,
                responses: responses, members: SchedulingTestSupport.members)
            #expect(counts.accepted == 0)
            #expect(counts.needsAnswer == 5)
        }
        let originalTerm = try event.termIdentity()
        let returnedTerm = try returned.termIdentity()
        #expect(originalTerm != returnedTerm)
    }

    @Test func cancelReopenAndForeignOpenCannotPretendToReleaseTheFact() throws {
        let event = CompletionTestData.event(status: .open)
        let established = try SchedulingTestSupport.establish(event)
        var foreignOpen = established
        foreignOpen.status = .open
        let foreignStatus = SchedulingTestSupport.status(foreignOpen, responses: [])
        #expect(foreignStatus == .scheduled)
        let cancelled = try MovieNightEventChange(baseline: established, status: .cancelled)
            .apply(to: established, actorID: event.proposerUserId)
        #expect(!cancelled.hasExplicitScheduling)
        #expect(cancelled.status == .cancelled)
        let reopened = try MovieNightEventChange(baseline: cancelled, status: .open)
            .apply(to: cancelled, actorID: event.proposerUserId)
        #expect(!reopened.hasExplicitScheduling)
        let reopenedStatus = SchedulingTestSupport.status(reopened, responses: [])
        #expect(reopenedStatus == .open)
        let completed = try CompletionTestData.completed(established)
        #expect(completed.phaseTitle == "Abgeschlossen")
        #expect(throws: MovieNightPlanningError.conflict) {
            try SchedulingTestSupport.command(completed).apply(to: completed, actorID: event.proposerUserId)
        }
    }
}
