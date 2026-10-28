import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightReminderOpeningVerifierTests {
    private typealias Support = MovieNightReminderPlannerTestSupport

    private func fixture() throws -> (MovieNightEvent, MovieNightReminderChoice,
                                      MovieNightReminderOpeningContext, MovieNightReminderDeliveryReceipt) {
        let event = try Support.established(Support.event())
        let plan = try Support.plan(Support.choice(event), source: Support.source(event))
        let request = try #require(plan.requests.first)
        let context = try #require(MovieNightReminderOpeningContext(requestID: request.id, payload: request.payload))
        return (event, try #require(plan.choices.first), context,
            MovieNightReminderDeliveryReceipt(requestID: request.id, payload: request.payload, confirmedAt: Support.now))
    }

    @Test func actualRequestAndAllPersistedIdentitiesAreRequired() throws {
        let (_, choice, context, receipt) = try fixture()
        #expect(MovieNightReminderOpeningVerifier.persisted(context, choices: [choice], receipts: [receipt]) == .ready)
        #expect(MovieNightReminderOpeningContext(requestID: "ff.act.forged", payload: context.payload) == nil)
        #expect(!MovieNightReminderOpeningVerifier.persisted(context, choices: [choice], receipts: []).permitsOpening)
        #expect(!MovieNightReminderOpeningVerifier.persisted(context, choices: [], receipts: [receipt]).permitsOpening)
    }

    @Test(arguments: ["choice", "generation", "disabled", "terminated", "term"])
    func supersededAndDisabledChoicesAreTerminal(kind: String) throws {
        let (_, original, context, receipt) = try fixture()
        var choice = original
        switch kind {
        case "choice": choice.choiceID = UUID()
        case "generation": choice.generation += 1
        case "disabled":
            choice.leadTime = .off
            choice.endReason = .disabled
            choice.evidence = MovieNightReminderEvidence(state: .disabled, term: nil, message: nil)
        case "terminated":
            choice.endReason = .completed
            choice.evidence = MovieNightReminderEvidence(state: .completed, term: nil, message: nil)
        default:
            let term = try MovieNightTermIdentity(groupID: context.payload.groupID,
                eventID: context.payload.eventID, revisionID: UUID(), start: context.payload.term.date)
            choice.evidence = MovieNightReminderEvidence(state: .ready, term: term, message: original.evidence?.message)
        }
        #expect(!MovieNightReminderOpeningVerifier.persisted(context, choices: [choice], receipts: [receipt]).permitsOpening)
    }

    @Test func namesNeverProveTheRecipientAndMemberRemovalIsTerminal() throws {
        let (event, _, context, _) = try fixture()
        let wrong = MovieNightReminderOpeningVerifier.target(context, events: [event], responses: [],
            memberIDs: [Support.member, Support.other], selectedMemberID: Support.other, groupID: event.groupId)
        if case .profileRequired = wrong {} else { Issue.record("Wrong UUID must require explicit manual profile selection") }
        let removed = MovieNightReminderOpeningVerifier.target(context, events: [event], responses: [],
            memberIDs: [Support.other], selectedMemberID: Support.member, groupID: event.groupId)
        #expect(!removed.permitsOpening)
    }

    @Test(arguments: ["removed", "moved", "revision", "cancelled", "completed", "declined", "reopened"])
    func currentStoreAlwaysWinsOverTheReminder(kind: String) throws {
        let (original, _, context, _) = try fixture()
        var event = original
        var responses: [MovieNightResponse] = []
        switch kind {
        case "moved": event.proposedStart = event.proposedStart.addingTimeInterval(600)
        case "revision": event = try Support.moved(event, start: event.proposedStart)
        case "cancelled": event.status = .cancelled
        case "completed":
            event.completionPayload = try MovieNightCompletionPayload(MovieNightCompletion(
                eventID: event.id, groupID: event.groupId, completedAt: Support.now,
                actorUserID: Support.member, watchedDate: Support.now))
        case "declined": responses = [try PlanningTestSupport.bound(.declined, event: event)]
        case "reopened": event.schedulingPayload = nil
        default: break
        }
        let result = MovieNightReminderOpeningVerifier.target(context, events: kind == "removed" ? [] : [event],
            responses: responses, memberIDs: [Support.member], selectedMemberID: Support.member, groupID: event.groupId)
        #expect(!result.permitsOpening)
        #expect(original.completionPayload == nil)
    }

    @Test func begunUnchangedScheduledNightCanBeReadWithoutWritingAttendanceOrCompletion() throws {
        let (event, _, context, _) = try fixture()
        let before = event
        let result = MovieNightReminderOpeningVerifier.target(context, events: [event], responses: [],
            memberIDs: [Support.member], selectedMemberID: Support.member, groupID: event.groupId)
        #expect(result == .ready)
        #expect(event == before)
        #expect(event.completionPayload == nil)
    }

    @Test func stableOSSlotDoesNotCollapseDifferentDeliveryGenerations() throws {
        let (event, choice, context, _) = try fixture()
        var changed = event
        changed.note = "Neue Information"
        let next = try Support.plan(choice, source: Support.source(changed))
        let request = try #require(next.requests.first)
        let later = try #require(MovieNightReminderOpeningContext(requestID: request.id, payload: request.payload))
        #expect(context.requestID == later.requestID)
        #expect(context.deliveryIdentity != later.deliveryIdentity)
    }
}
