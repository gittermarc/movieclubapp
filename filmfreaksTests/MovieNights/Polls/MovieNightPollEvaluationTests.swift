import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightPollEvaluationTests {
    @Test func membersJoinLeaveAndExplicitOpenOptionsAreCounted() throws {
        let poll = try PollTestSupport.poll()
        let ballot = try PollTestSupport.ballot(poll: poll, memberID: PollTestSupport.creator)
        let newMember = UUID()
        let result = try MovieNightDatePollEvaluation.project(poll: poll, ballots: [ballot],
            currentMemberIDs: [PollTestSupport.creator, newMember], ownMemberID: newMember)
        #expect(result.options[0].yes == 1)
        #expect(result.options[0].open == 1)
        #expect(result.options[1].open == 2)
        #expect(result.options[0].ownDecision == nil)
        let afterLeaving = try MovieNightDatePollEvaluation.project(poll: poll, ballots: [ballot],
            currentMemberIDs: [newMember], ownMemberID: newMember)
        #expect(afterLeaving.options[0].yes == 0)
        #expect(afterLeaving.options[0].open == 1)
        #expect(afterLeaving.usedBallotRevisions.isEmpty)
    }

    @Test func rankingUsesYesThenMaybeThenTimeAndRetainsVisibleTies() throws {
        let options = [MovieNightPollDateOption(utcMinute: 30_000_063), .init(utcMinute: 30_000_061),
                       .init(utcMinute: 30_000_062), .init(utcMinute: 30_000_064)]
        let command = try MovieNightPollCommand.createDatePoll(groupID: "ranking", creatorID: PollTestSupport.creator,
            title: "Termine", options: options, planningTimeZoneID: "UTC", now: PollTestSupport.now)
        guard case .create(let poll) = command.mutation else { Issue.record("Expected poll"); return }
        let answers: [MovieNightPollAnswer] = [.init(optionID: options[0].id, decision: .yes),
            .init(optionID: options[1].id, decision: .yes), .init(optionID: options[2].id, decision: .maybe)]
        let own = try MovieNightPollCommand.answer(poll: poll, baseline: nil, memberID: poll.creatorID,
            answers: answers, now: PollTestSupport.now)
        guard case .ballot(_, _, let ballot) = own.mutation else { Issue.record("Expected ballot"); return }
        let result = try MovieNightDatePollEvaluation.project(poll: poll, ballots: [ballot],
            currentMemberIDs: [poll.creatorID], ownMemberID: poll.creatorID)
        #expect(result.options.map(\.option.id) == [options[1].id, options[0].id, options[2].id, options[3].id])
        #expect(result.options.map(\.rank) == [1, 1, 3, 4])
        #expect(result.options.map(\.isTied) == [true, true, false, false])
        #expect(result.usedBallotRevisions == [.init(memberID: poll.creatorID, revision: ballot.revision)])
    }

    @Test func conflictingDuplicatesRemainOpenInsteadOfTimestampSelectionOrUnion() throws {
        let poll = try PollTestSupport.poll()
        let first = try PollTestSupport.ballot(poll: poll, memberID: PollTestSupport.member)
        let second = try PollTestSupport.ballot(poll: poll, memberID: PollTestSupport.member, decision: .no)
        let conflicting = try MovieNightDatePollEvaluation.project(poll: poll, ballots: [first, second],
            currentMemberIDs: [first.memberID], ownMemberID: first.memberID)
        #expect(conflicting.options[0].yes == 0)
        #expect(conflicting.options[0].no == 0)
        #expect(conflicting.options[0].open == 1)
        #expect(conflicting.ignoredMembers == [first.memberID])
        let duplicateDelivery = try MovieNightDatePollEvaluation.project(poll: poll, ballots: [first, first],
            currentMemberIDs: [first.memberID], ownMemberID: first.memberID)
        #expect(duplicateDelivery.options[0].yes == 1)
        #expect(duplicateDelivery.usedBallotRevisions.count == 1)
    }
}

extension MovieNightPollEvaluationTests {
    @Test func aSingleProjectionExplainsAllCountsWithoutExtendingTheFrozenResult() throws {
        let poll = try PollTestSupport.poll()
        let option = try poll.dateContent().options[0]
        let own = try PollTestSupport.ballot(poll: poll, memberID: poll.creatorID, decision: .maybe)
        var opaque = try PollTestSupport.ballot(poll: poll, memberID: PollTestSupport.member)
        opaque.schemaVersion = 99
        let departed = try PollTestSupport.ballot(poll: poll, memberID: UUID())
        let elsewhere = try PollTestSupport.poll(groupID: "Anderer Club", id: poll.id)
        let foreign = try PollTestSupport.ballot(poll: elsewhere, memberID: own.memberID, decision: .no)
        let current: Set<UUID> = [own.memberID, opaque.memberID, UUID()]
        let ballots = [own, own, opaque, departed, foreign]
        let projection = try MovieNightDatePollEvaluation.projectWithDecisions(poll: poll, ballots: ballots,
            currentMemberIDs: current, ownMemberID: own.memberID)
        let saved = projection.evaluation
        let frozen = try MovieNightDatePollEvaluation.project(poll: poll, ballots: ballots,
            currentMemberIDs: current, ownMemberID: own.memberID)
        let roundTrip = try MovieNightPollCanonical.value(frozen)
        #expect(saved == frozen && saved == roundTrip)
        #expect(saved.ignoredMembers == [opaque.memberID])
        #expect(saved.usedBallotRevisions == [.init(memberID: own.memberID, revision: own.revision)])
        #expect(projection.decisions == [own.memberID: [option.id: .maybe]])
        for count in saved.options {
            let votes = projection.decisions.values.compactMap { $0[count.option.id] }
            #expect(count.open == current.count - votes.count)
            #expect(count.yes == 0 && count.no == 0 && count.maybe == votes.count)
            #expect(count.ownDecision == projection.decisions[own.memberID]?[count.option.id])
        }
    }

    @Test func aWithdrawnBallotHasARevisionAndNoDecisionInAnyCard() throws {
        let poll = try PollTestSupport.poll()
        let own = try PollTestSupport.ballot(poll: poll, memberID: poll.creatorID)
        let command = try MovieNightPollCommand.answer(poll: poll, baseline: own,
            memberID: own.memberID, answers: [], now: PollTestSupport.now)
        guard case .ballot(_, _, let reset) = command.mutation else { throw MovieNightPollError.unreadable }
        let projection = try MovieNightDatePollEvaluation.projectWithDecisions(poll: poll, ballots: [reset],
            currentMemberIDs: [own.memberID], ownMemberID: own.memberID)
        #expect(projection.decisions[own.memberID]?.isEmpty == true)
        #expect(projection.evaluation.options.allSatisfy { $0.open == 1 && $0.ownDecision == nil })
        #expect(projection.evaluation.ignoredMembers.isEmpty)
        #expect(projection.evaluation.usedBallotRevisions == [.init(memberID: own.memberID, revision: reset.revision)])
    }
}
