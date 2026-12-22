import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightPollFinalizationPlanTests {
    @Test func explicitNonLeadingChoiceKeepsReservedIdentityTextsAndStableSchedulingFact() throws {
        var poll = try PollTestSupport.poll()
        poll.title = "  Unser Titel mit Umlauten: Grüner Abend  "
        poll.note = "Erste Zeile\n\n  Ungekürzte zweite Zeile\n"
        let first = try PollFinalizationTestSupport.option(poll)
        let second = try PollFinalizationTestSupport.option(poll, at: 1)
        let ballot = try PollTestSupport.ballot(poll: poll, memberID: poll.creatorID, decision: .yes)
        let operation = UUID()
        let plan = try MovieNightPollFinalizationPlan(baseline: poll, selectedOptionID: second.id,
            actorID: poll.creatorID, actorName: "Ersteller", memberIDs: [poll.creatorID, PollTestSupport.member],
            ballots: [ballot], operationID: operation, now: PollFinalizationTestSupport.now)
        let event = plan.resultEvent
        let term = try event.termIdentity()
        let scheduling = try event.schedulingState()
        let evaluation = try #require(plan.evaluation)
        #expect(evaluation.options.first?.option.id == first.id)
        #expect(plan.selectedOptionID == second.id)
        #expect(event.id == poll.resultEventID && event.groupId == poll.groupId)
        #expect(event.proposedStart == second.startDate)
        #expect(event.note == poll.title + "\n\n" + (poll.note ?? ""))
        #expect(event.suggestedMovie == nil && event.completionPayload == nil)
        #expect(event.status == .scheduled && event.hasExplicitScheduling)
        #expect(event.createdAt == plan.requestedAt && event.updatedAt == plan.requestedAt)
        #expect(term.revisionID == operation)
        #expect(scheduling?.operationID == operation && scheduling?.memberID == poll.creatorID)
        #expect(scheduling?.changedAt == plan.requestedAt)
        let counts = MovieNightEffectiveResponses.counts(event: event, responses: [],
            members: [poll.creatorID, PollTestSupport.member])
        #expect(counts.accepted == 0 && counts.declined == 0 && counts.open == 2)
    }

    @Test func frozenEvaluationRetainsTiesOpenAnswersAndOriginalRevisionsAfterLateBallot() throws {
        let poll = try PollTestSupport.poll()
        let first = try PollFinalizationTestSupport.option(poll)
        let creatorBallot = try PollTestSupport.ballot(poll: poll, memberID: poll.creatorID, decision: .maybe)
        let plan = try MovieNightPollFinalizationPlan(baseline: poll, selectedOptionID: first.id,
            actorID: poll.creatorID, actorName: "Ersteller", memberIDs: [poll.creatorID, PollTestSupport.member],
            ballots: [], now: PollFinalizationTestSupport.now)
        let evaluation = try #require(plan.evaluation)
        #expect(evaluation.options.count == 2)
        for count in evaluation.options {
            #expect(count.rank == 1 && count.isTied)
            #expect(count.open == 2 && count.yes == 0 && count.maybe == 0 && count.no == 0)
        }
        let claimed = try plan.claimedPoll
        let live = try MovieNightDatePollEvaluation.project(poll: claimed, ballots: [creatorBallot],
            currentMemberIDs: [poll.creatorID, PollTestSupport.member], ownMemberID: nil)
        let frozen = try claimed.finalizationPlan()
        #expect(live.usedBallotRevisions.count == 1)
        #expect(frozen?.evaluation == plan.evaluation)
        #expect(frozen?.evaluation?.usedBallotRevisions.isEmpty == true)
    }

    @Test func planAndStatusRoundTripWithoutNewOperationOrDates() throws {
        let poll = try PollTestSupport.poll()
        let option = try PollFinalizationTestSupport.option(poll)
        let ballot = try PollTestSupport.ballot(poll: poll, memberID: poll.creatorID)
        let plan = try MovieNightPollFinalizationPlan(baseline: poll, selectedOptionID: option.id,
            actorID: poll.creatorID, actorName: "Mitglied", memberIDs: [poll.creatorID],
            ballots: [ballot], now: PollFinalizationTestSupport.now)
        let canonical = try plan.canonicalized()
        let claim = try canonical.claimedPoll
        let attempt = UUID()
        let delivery = try canonical.deliveryPoll(attemptID: attempt)
        let resolved = try canonical.resolvedPoll(deliveryAttemptID: attempt)
        let resolvedPlan = try resolved.finalizationPlan()
        let deliveryAttempt = try resolved.finalizationDeliveryAttemptID()
        #expect(canonical == plan)
        #expect(claim.resultEventID == delivery.resultEventID && delivery.resultEventID == resolved.resultEventID)
        #expect(claim.revision == plan.operationID && resolved.revision == plan.operationID)
        #expect(claim.updatedAt == plan.requestedAt && resolved.updatedAt == plan.requestedAt)
        #expect(resolvedPlan == plan)
        #expect(deliveryAttempt == attempt)
        let status = try resolved.status()
        #expect(status == .resolved)
        let secondEncoding = try canonical.canonicalized()
        #expect(secondEncoding == canonical)
    }

    @Test func missingCreatorExpiredOrUnknownOptionAndCancelledPollCannotProduceAPlan() throws {
        let poll = try PollTestSupport.poll()
        let option = try PollFinalizationTestSupport.option(poll)
        #expect(throws: MovieNightPollError.permissionDenied) {
            _ = try MovieNightPollFinalizationPlan(baseline: poll, selectedOptionID: option.id,
                actorID: PollTestSupport.member, actorName: "Fremdes Mitglied",
                memberIDs: [poll.creatorID, PollTestSupport.member], ballots: [], now: PollFinalizationTestSupport.now)
        }
        #expect(throws: MovieNightPollError.permissionDenied) {
            _ = try MovieNightPollFinalizationPlan(baseline: poll, selectedOptionID: option.id,
                actorID: poll.creatorID, actorName: "Nicht mehr Mitglied", memberIDs: [], ballots: [],
                now: PollFinalizationTestSupport.now)
        }
        #expect(throws: (any Error).self) {
            _ = try MovieNightPollFinalizationPlan(baseline: poll, selectedOptionID: option.id,
                actorID: poll.creatorID, actorName: "Mitglied", memberIDs: [poll.creatorID], ballots: [], now: option.startDate)
        }
        #expect(throws: (any Error).self) {
            _ = try MovieNightPollFinalizationPlan(baseline: poll, selectedOptionID: UUID(),
                actorID: poll.creatorID, actorName: "Mitglied", memberIDs: [poll.creatorID], ballots: [],
                now: PollFinalizationTestSupport.now)
        }
        var cancelled = poll
        cancelled.statusPayload = try .init(MovieNightPollStatusContent(status: .cancelled))
        #expect(throws: (any Error).self) {
            _ = try MovieNightPollFinalizationPlan(baseline: cancelled, selectedOptionID: option.id,
                actorID: poll.creatorID, actorName: "Mitglied", memberIDs: [poll.creatorID], ballots: [],
                now: PollFinalizationTestSupport.now)
        }
    }

    @Test func explicitSchedulingRemainsEstablishedWhenEveryMemberDeclines() throws {
        let poll = try PollTestSupport.poll()
        let option = try PollFinalizationTestSupport.option(poll)
        let plan = try MovieNightPollFinalizationPlan(baseline: poll, selectedOptionID: option.id,
            actorID: poll.creatorID, actorName: "Mitglied", memberIDs: [poll.creatorID, PollTestSupport.member],
            ballots: [], now: PollFinalizationTestSupport.now)
        let responses = try [poll.creatorID, PollTestSupport.member].map {
            try PlanningTestSupport.bound(.declined, event: plan.resultEvent, userID: $0)
        }
        let status = MovieNightEffectiveResponses.status(event: plan.resultEvent, responses: responses,
            members: [poll.creatorID, PollTestSupport.member])
        let counts = MovieNightEffectiveResponses.counts(event: plan.resultEvent, responses: responses,
            members: [poll.creatorID, PollTestSupport.member])
        #expect(status == .scheduled)
        #expect(counts.declined == 2 && counts.accepted == 0 && counts.open == 0)
        #expect(plan.resultEvent.hasExplicitScheduling)
    }
}

extension MovieNightPollFinalizationPlanTests {
    @Test func equalApprovalRanksKeepTheirTieAndTheLastDateCanStillBecomeTheOnlyResult() throws {
        let options: [MovieNightPollDateOption] = [
            .init(utcMinute: 30_000_240), .init(utcMinute: 30_000_180),
            .init(utcMinute: 30_000_120), .init(utcMinute: 30_000_060)
        ]
        let command = try MovieNightPollCommand.createDatePoll(groupID: "Abend", creatorID: PollTestSupport.creator,
            title: "Ein Filmabend", options: options, planningTimeZoneID: "Europe/Berlin", now: PollTestSupport.now)
        guard case .create(let poll) = command.mutation else { throw MovieNightPollError.unreadable }
        let answers: [MovieNightPollAnswer] = [
            .init(optionID: options[0].id, decision: .no), .init(optionID: options[1].id, decision: .maybe),
            .init(optionID: options[2].id, decision: .yes), .init(optionID: options[3].id, decision: .yes)
        ]
        let submit = try MovieNightPollCommand.answer(poll: poll, baseline: nil, memberID: poll.creatorID,
            answers: answers, now: PollTestSupport.now)
        guard case .ballot(_, _, let ballot) = submit.mutation else { throw MovieNightPollError.unreadable }
        let plan = try MovieNightPollFinalizationPlan(baseline: poll, selectedOptionID: options[0].id,
            actorID: poll.creatorID, actorName: "Ersteller", memberIDs: [poll.creatorID, PollTestSupport.member],
            ballots: [ballot], now: PollFinalizationTestSupport.now)
        let counts = try #require(plan.evaluation?.options)
        #expect(counts.map(\.rank) == [1, 1, 3, 4])
        #expect(counts.map(\.isTied) == [true, true, false, false])
        #expect(counts.map(\.option.id) == options.reversed().map(\.id))
        #expect(plan.matchesReviewedDateVotes([ballot, ballot]))
        var newRevision = ballot
        newRevision.revision = UUID()
        #expect(!plan.matchesReviewedDateVotes([newRevision]))
        let event = plan.resultEvent
        #expect(event.id == poll.resultEventID && event.proposedStart == options[0].startDate)
        #expect(event.note == poll.title && event.suggestedMovie == nil && event.hasExplicitScheduling)
        let responses = MovieNightEffectiveResponses.counts(event: event, responses: [], members: Set(plan.memberIDs))
        #expect(responses.open == 2 && responses.accepted == 0 && responses.declined == 0)
    }
}
