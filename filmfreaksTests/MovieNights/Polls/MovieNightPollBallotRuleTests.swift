import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightPollBallotRuleTests {
    @Test func elapsedDatesRemainWritableAndAResetKeepsTheOtherDecision() throws {
        let poll = try PollTestSupport.poll()
        let options = try poll.dateContent().options
        let member = PollTestSupport.member
        let first = try MovieNightPollCommand.answer(poll: poll, baseline: nil, memberID: member,
            answers: [.init(optionID: options[0].id, decision: .maybe),
                      .init(optionID: options[1].id, decision: .no)], now: options[0].startDate)
        let applied = try first.apply(currentPoll: poll, currentBallot: nil,
            actorID: member, now: options[0].startDate)
        let baseline = try #require(applied.ballot)
        let later = options[1].startDate.addingTimeInterval(60)
        let reset = try MovieNightPollCommand.answer(poll: poll, baseline: baseline, memberID: member,
            answers: [.init(optionID: options[0].id, decision: .maybe)], now: later)
        let change = try reset.apply(currentPoll: poll, currentBallot: baseline, actorID: member, now: later)
        let replacement = try #require(change.ballot)
        #expect(change.poll == nil && replacement.revision == reset.id && replacement.revision != baseline.revision)
        let saved = try replacement.dateContent(for: poll)
        #expect(saved.answers == [.init(optionID: options[0].id, decision: .maybe)])
        let projected = try MovieNightDatePollEvaluation.project(poll: poll, ballots: [replacement],
            currentMemberIDs: [member], ownMemberID: member)
        #expect(projected.options[0].ownDecision == .maybe && projected.options[0].maybe == 1)
        #expect(projected.options[1].ownDecision == nil && projected.options[1].open == 1)
    }

    @Test func twoMembersReplaceOnlyTheirOwnIndependentSets() throws {
        let poll = try PollTestSupport.poll()
        let first = try PollTestSupport.ballot(poll: poll, memberID: PollTestSupport.creator)
        let second = try PollTestSupport.ballot(poll: poll, memberID: PollTestSupport.member, decision: .maybe)
        for ballot in [first, second] {
            let command = MovieNightPollCommand(id: ballot.revision,
                mutation: .ballot(poll: poll, baseline: nil, replacement: ballot))
            let change = try command.apply(currentPoll: poll, currentBallot: nil, actorID: ballot.memberID, now: PollTestSupport.now)
            #expect(change.ballot == ballot)
            #expect(change.poll == nil)
        }
        let result = try MovieNightDatePollEvaluation.project(poll: poll, ballots: [first, second],
            currentMemberIDs: [PollTestSupport.creator, PollTestSupport.member], ownMemberID: PollTestSupport.member)
        #expect(result.options[0].yes == 1)
        #expect(result.options[0].maybe == 1)
        #expect(result.options[0].ownDecision == .maybe)
    }

    @Test func ownMultiDeviceBaselineConflictNeverUnionsAnswers() throws {
        let poll = try PollTestSupport.poll()
        let baseline = try PollTestSupport.ballot(poll: poll, memberID: PollTestSupport.member)
        let option = try poll.dateContent().options[1]
        let first = try MovieNightPollCommand.answer(poll: poll, baseline: baseline, memberID: baseline.memberID,
            answers: [.init(optionID: option.id, decision: .maybe)], now: PollTestSupport.now)
        let second = try MovieNightPollCommand.answer(poll: poll, baseline: baseline, memberID: baseline.memberID,
            answers: [.init(optionID: option.id, decision: .no)], now: PollTestSupport.now)
        let firstChange = try first.apply(currentPoll: poll, currentBallot: baseline,
            actorID: baseline.memberID, now: PollTestSupport.now)
        let applied = try #require(firstChange.ballot)
        #expect(throws: MovieNightPollError.conflict) {
            _ = try second.apply(currentPoll: poll, currentBallot: applied, actorID: baseline.memberID, now: PollTestSupport.now)
        }
        let submitted = try applied.dateContent(for: poll)
        #expect(submitted.answers == [.init(optionID: option.id, decision: .maybe)])
        #expect(applied.revision == first.id)
    }

    @Test func withdrawalKeepsARevisionEvenWhenNoBallotWasLoaded() throws {
        let poll = try PollTestSupport.poll()
        let old = try PollTestSupport.ballot(poll: poll, memberID: PollTestSupport.member)
        let delayed = MovieNightPollCommand(id: old.revision, mutation: .ballot(poll: poll, baseline: nil, replacement: old))
        let withdrawal = try MovieNightPollCommand.answer(poll: poll, baseline: nil,
            memberID: old.memberID, answers: [], now: PollTestSupport.now)
        let withdrawalChange = try withdrawal.apply(currentPoll: poll, currentBallot: nil,
            actorID: old.memberID, now: PollTestSupport.now)
        let tombstone = try #require(withdrawalChange.ballot)
        #expect(try tombstone.dateContent(for: poll).answers.isEmpty)
        #expect(tombstone.revision == withdrawal.id)
        #expect(throws: MovieNightPollError.conflict) {
            _ = try delayed.apply(currentPoll: poll, currentBallot: tombstone, actorID: old.memberID, now: PollTestSupport.now)
        }
        let same = try MovieNightPollCommand.answer(poll: poll, baseline: tombstone, memberID: old.memberID,
            answers: [], now: PollTestSupport.now)
        let result = try same.apply(currentPoll: poll, currentBallot: tombstone, actorID: old.memberID, now: PollTestSupport.now)
        #expect(result.isUnchanged)
    }

    @Test func wrongActorOptionsGroupsAndContentRevisionsAreNotVotes() throws {
        let poll = try PollTestSupport.poll()
        let ballot = try PollTestSupport.ballot(poll: poll, memberID: PollTestSupport.member)
        let command = MovieNightPollCommand(id: ballot.revision, mutation: .ballot(poll: poll, baseline: nil, replacement: ballot))
        #expect(throws: MovieNightPollError.permissionDenied) {
            try command.validate(actorID: PollTestSupport.creator, now: PollTestSupport.now)
        }
        #expect(throws: (any Error).self) {
            _ = try MovieNightPollCommand.answer(poll: poll, baseline: ballot, memberID: ballot.memberID,
                answers: [.init(optionID: UUID(), decision: .yes)], now: PollTestSupport.now)
        }
        var foreign = ballot
        foreign.payload = try MovieNightPollPayload(MovieNightDatePollBallotContent(contentRevision: UUID(), answers: []))
        let otherGroup = MovieNightPollBallot(groupId: poll.groupId + ".other", pollID: poll.id,
            memberID: ballot.memberID, revision: UUID(), updatedAt: PollTestSupport.now, payload: ballot.payload)
        let projection = try MovieNightDatePollEvaluation.project(poll: poll, ballots: [foreign, otherGroup],
            currentMemberIDs: [ballot.memberID], ownMemberID: ballot.memberID)
        #expect(projection.options.allSatisfy { $0.open == 1 && $0.yes == 0 })
        #expect(projection.usedBallotRevisions.isEmpty)
    }
}
