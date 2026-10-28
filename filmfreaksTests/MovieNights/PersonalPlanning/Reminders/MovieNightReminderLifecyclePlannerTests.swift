import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightReminderLifecyclePlannerTests {
    private typealias Support = MovieNightReminderPlannerTestSupport

    @Test func onlyACurrentOwnDeclinePausesAndCurrentAnswersOutrankStaleOnes() throws {
        let original = try Support.established(Support.event())
        let decline = try PlanningTestSupport.bound(.declined, event: original)
        let choice = Support.choice(original)
        let paused = try Support.plan(choice, source: Support.source(original, responses: [decline]))
        #expect(paused.outcomes.first?.state == .declined)
        #expect(paused.requests.isEmpty)
        let moved = try Support.established(Support.moved(original,
            start: original.proposedStart.addingTimeInterval(3_600)))
        let oldDecline = try Support.plan(choice, source: Support.source(moved, responses: [decline]))
        #expect(oldDecline.requests.count == 1)
        let currentAcceptance = try PlanningTestSupport.bound(.accepted, event: moved)
        var newerStale = decline
        newerStale.respondedAt = currentAcceptance.respondedAt.addingTimeInterval(100)
        let matchingWins = try Support.plan(choice,
            source: Support.source(moved, responses: [newerStale, currentAcceptance]))
        #expect(matchingWins.requests.count == 1)
        let somebodyElse = try PlanningTestSupport.bound(.declined, event: moved, userID: Support.other)
        let otherDecline = try Support.plan(choice, source: Support.source(moved,
            responses: [somebodyElse], members: [Support.member, Support.other]))
        #expect(otherDecline.requests.count == 1)
    }

    @Test func movedProposalResumesAndReturningToTheOriginalTermCannotReviveOldReceipts() throws {
        let original = try Support.established(Support.event())
        let initial = try Support.plan(Support.choice(original), source: Support.source(original))
        let firstChoice = try #require(initial.choices.first)
        let firstRequest = try #require(initial.requests.first)
        let moved = try Support.moved(original, start: original.proposedStart.addingTimeInterval(3_600))
        let proposal = try Support.plan(firstChoice, source: Support.source(moved))
        #expect(proposal.outcomes.first?.state == .proposal)
        #expect(proposal.requests.isEmpty)
        let established = try Support.established(moved)
        let resumed = try Support.plan(try #require(proposal.choices.first), source: Support.source(established))
        #expect(resumed.requests.count == 1)
        #expect(resumed.choices.first?.choiceID == firstChoice.choiceID)
        let returned = try Support.plan(try #require(resumed.choices.first), source: Support.source(original))
        let returnedChoice = try #require(returned.choices.first)
        #expect(returnedChoice.choiceID == firstChoice.choiceID)
        #expect(returnedChoice.generation > firstChoice.generation)
        #expect(returned.requests.first?.id == firstRequest.id)
        #expect(!firstRequest.payload.matches(returnedChoice))
        let receipt = MovieNightReminderDeliveryReceipt(requestID: firstRequest.id,
            payload: firstRequest.payload, confirmedAt: Support.now)
        #expect(receipt.matches(firstChoice))
        #expect(!receipt.matches(returnedChoice))
    }

    @Test(arguments: [MovieNightReminderState.removed, .membershipLost, .groupAccessLost, .cancelled, .completed])
    func terminalSourcesRemainEndedAfterRestoringTheSameUUID(state: MovieNightReminderState) throws {
        let event = try Support.established(Support.event())
        let initial = try Support.plan(Support.choice(event), source: Support.source(event))
        var changed = event
        let terminal: MovieNightReminderSource
        switch state {
        case .removed: terminal = .removed
        case .membershipLost: terminal = .membershipLost
        case .groupAccessLost: terminal = .groupAccessLost
        case .cancelled:
            changed.status = .cancelled
            terminal = Support.source(changed)
        default:
            changed.completionPayload = try MovieNightCompletionPayload(MovieNightCompletion(
                eventID: event.id, groupID: event.groupId, completedAt: Support.now,
                actorUserID: Support.member, watchedDate: Support.now))
            terminal = Support.source(changed)
        }
        let ended = try Support.plan(try #require(initial.choices.first), source: terminal)
        #expect(ended.choices.first?.endReason == state)
        #expect(ended.requests.isEmpty)
        let restored = try Support.plan(try #require(ended.choices.first), source: Support.source(event))
        #expect(restored.choices == ended.choices)
        #expect(restored.outcomes.first?.state == state)
        #expect(restored.requests.isEmpty)
    }

    @Test(arguments: [MovieNightReminderState.notLoaded, .partial, .temporary, .missingFacts,
        .unreadablePlanning, .unreadableScheduling, .unreadableCompletion])
    func unknownSourcesPauseWithoutDeletingOptInAndCanRecover(state: MovieNightReminderState) throws {
        let event = try Support.established(Support.event())
        let initial = try Support.plan(Support.choice(event), source: Support.source(event))
        let unknown = try Support.plan(try #require(initial.choices.first), source: .unresolved(state))
        #expect(unknown.outcomes.first?.state == state)
        #expect(unknown.choices.first?.endReason == nil)
        #expect(unknown.requests.isEmpty)
        let recovered = try Support.plan(try #require(unknown.choices.first), source: Support.source(event))
        #expect(recovered.requests.count == 1)
        #expect(recovered.choices.first?.choiceID == initial.choices.first?.choiceID)
        #expect(recovered.requests.first?.id == initial.requests.first?.id)
        if state == .notLoaded || state == .partial || state == .temporary {
            #expect(recovered.choices.first?.generation == initial.choices.first?.generation)
        } else {
            #expect(recovered.choices.first?.generation != initial.choices.first?.generation)
        }
    }

    @Test(arguments: ["planning", "scheduling", "completion"])
    func damagedRequiredEnvelopesBlockWithoutEnding(choice: String) throws {
        var event = try Support.established(Support.event())
        let personal = Support.choice(event)
        let expected: MovieNightReminderState
        switch choice {
        case "planning":
            event.planningPayload = MovieNightPlanningPayload(cloudString: "{broken}")
            expected = .unreadablePlanning
        case "scheduling":
            event.schedulingPayload = MovieNightPlanningPayload(cloudString: "{broken}")
            expected = .unreadableScheduling
        default:
            event.completionPayload = MovieNightCompletionPayload(cloudString: "{\"schemaVersion\":99}")
            expected = .unreadableCompletion
        }
        let plan = try Support.plan(personal, source: Support.source(event))
        #expect(plan.outcomes.first?.state == expected)
        #expect(plan.choices.first?.endReason == nil)
        #expect(plan.requests.isEmpty)
    }

    @Test func filmAndNoteChangesUpdateTheMessageWithoutInventingAnotherOptIn() throws {
        var event = try Support.established(Support.event())
        let initial = try Support.plan(Support.choice(event), source: Support.source(event))
        event.suggestedMovie = MovieNightMovieRef(movieId: UUID(), title: "Ein neuer Film",
            year: "", posterPath: nil, tmdbId: nil)
        event.note = "Popcorn mitbringen"
        let changed = try Support.plan(try #require(initial.choices.first), source: Support.source(event))
        #expect(changed.choices.first?.choiceID == initial.choices.first?.choiceID)
        #expect(changed.choices.first?.changedAt == initial.choices.first?.changedAt)
        #expect(changed.requests.first?.payload.term == initial.requests.first?.payload.term)
        #expect(changed.requests.first?.message.title == "Filmabend: Ein neuer Film")
        #expect(changed.requests.first?.message.body.contains("Popcorn mitbringen") == true)
        #expect(changed.choices.first?.generation != initial.choices.first?.generation)
        let changedChoice = try #require(changed.choices.first)
        #expect(initial.requests.first?.payload.matches(changedChoice) == false)
    }
}
