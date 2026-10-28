import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightReminderOpeningGenerationTests {
    private typealias Support = MovieNightReminderPlannerTestSupport

    @Test func clockProgressPreservesOriginalReceiptButNeverCreatesCatchupRequests() throws {
        let event = try Support.established(Support.event())
        let initial = try Support.plan(Support.choice(event), source: Support.source(event))
        let request = try #require(initial.requests.first)
        let choice = try #require(initial.choices.first)
        let context = try #require(MovieNightReminderOpeningContext(requestID: request.id, payload: request.payload))
        let receipt = MovieNightReminderDeliveryReceipt(requestID: request.id, payload: request.payload, confirmedAt: Support.now)
        let elapsed = try Support.plan(choice, source: Support.source(event), at: request.fireDate)
        let begun = try Support.plan(try #require(elapsed.choices.first), source: Support.source(event),
            at: event.proposedStart.addingTimeInterval(60))
        #expect(elapsed.outcomes.first?.state == .leadElapsed)
        #expect(begun.outcomes.first?.state == .startPassed)
        #expect(elapsed.requests.isEmpty)
        #expect(begun.requests.isEmpty)
        #expect(begun.choices.first?.generation == choice.generation)
        #expect(MovieNightReminderOpeningVerifier.persisted(context, choices: begun.choices, receipts: [receipt]) == .ready)
        #expect(MovieNightReminderOpeningVerifier.target(context, events: [event], responses: [],
            memberIDs: [Support.member], selectedMemberID: Support.member, groupID: event.groupId) == .ready)
    }

    @Test(arguments: [MovieNightReminderState.notLoaded, .partial, .temporary])
    func unknownReadCannotDestroyTheOpeningItIsPreparing(state: MovieNightReminderState) throws {
        let event = try Support.established(Support.event())
        let initial = try Support.plan(Support.choice(event), source: Support.source(event))
        let original = try #require(initial.choices.first)
        let unknown = try Support.plan(original, source: .unresolved(state))
        #expect(unknown.choices == initial.choices)
        #expect(unknown.requests.isEmpty)
        #expect(unknown.outcomes.first?.state == state)
        let recovered = try Support.plan(try #require(unknown.choices.first), source: Support.source(event))
        #expect(recovered == initial)
        var changed = event
        changed.note = "Neue Quelleninformation"
        let updated = try Support.plan(original, source: Support.source(changed))
        #expect(updated.choices.first?.generation != original.generation)
    }

    @Test func clockBackwardsDoesNotReviveTheOldScheduleGeneration() throws {
        let event = try Support.established(Support.event())
        let initial = try Support.plan(Support.choice(event), source: Support.source(event))
        let choice = try #require(initial.choices.first)
        let begun = try Support.plan(choice, source: Support.source(event), at: event.proposedStart)
        let backwards = try Support.plan(try #require(begun.choices.first), source: Support.source(event))
        #expect(backwards.choices.first?.generation != choice.generation)
    }

    @Test(arguments: [MovieNightReminderState.declined, .proposal])
    func pastDeclineAndProposalRemainSourceChangesAndCannotReviveAnOldReceipt(state: MovieNightReminderState) throws {
        let event = try Support.established(Support.event())
        let initial = try Support.plan(Support.choice(event), source: Support.source(event))
        let choice = try #require(initial.choices.first)
        let request = try #require(initial.requests.first)
        let context = try #require(MovieNightReminderOpeningContext(requestID: request.id, payload: request.payload))
        let receipt = MovieNightReminderDeliveryReceipt(requestID: request.id,
            payload: request.payload, confirmedAt: Support.now)
        let past = event.proposedStart.addingTimeInterval(60)
        let begun = try Support.plan(choice, source: Support.source(event), at: past)
        var changed = event
        var responses: [MovieNightResponse] = []
        if state == .declined {
            responses = [try PlanningTestSupport.bound(.declined, event: event)]
        } else {
            changed.schedulingPayload = nil
        }
        let blocked = try Support.plan(try #require(begun.choices.first),
            source: Support.source(changed, responses: responses), at: past)
        let blockedChoice = try #require(blocked.choices.first)
        #expect(blocked.outcomes.first?.state == state)
        #expect(blockedChoice.generation != choice.generation)
        #expect(blocked.requests.isEmpty)
        let archive = try Support.plan(blockedChoice,
            source: .confirmedCheckpoint(try #require(blockedChoice.evidence)), at: past.addingTimeInterval(60))
        #expect(archive.outcomes.first?.state == state)
        #expect(archive.choices == blocked.choices)
        #expect(!MovieNightReminderOpeningVerifier.persisted(context, choices: archive.choices, receipts: [receipt]).permitsOpening)
        let scheduledAgain = try Support.plan(blockedChoice, source: Support.source(event), at: past)
        #expect(scheduledAgain.outcomes.first?.state == .startPassed)
        #expect(scheduledAgain.choices.first?.generation != choice.generation)
        #expect(!MovieNightReminderOpeningVerifier.persisted(context, choices: scheduledAgain.choices, receipts: [receipt]).permitsOpening)
    }
}
