import Foundation
import Testing
@testable import filmfreaks

struct MovieNightPollListProjectionTests {
    @Test func partialAnswersRemainOpenAndExplicitWithdrawalRestoresOwnOpenCount() throws {
        let poll = try PollTestSupport.poll()
        let ballot = try PollTestSupport.ballot(poll: poll, memberID: PollTestSupport.member)
        let members: Set<UUID> = [PollTestSupport.creator, PollTestSupport.member]

        let partial = MovieNightPollListProjection.project(polls: [poll], ballots: [ballot],
            memberIDs: members, ownMemberID: PollTestSupport.member, now: PollTestSupport.now)

        #expect(partial.open.count == 1)
        #expect(partial.open.first?.openAnswerCount == 1)
        #expect(partial.history.isEmpty)
        let withdrawalCommand = try MovieNightPollCommand.answer(poll: poll, baseline: ballot,
            memberID: PollTestSupport.member, answers: [], now: PollTestSupport.now)
        guard case .ballot(_, _, let withdrawal) = withdrawalCommand.mutation else {
            Issue.record("Withdrawal must remain a revisioned own ballot")
            return
        }
        let withdrawn = MovieNightPollListProjection.project(polls: [poll], ballots: [withdrawal],
            memberIDs: members, ownMemberID: PollTestSupport.member, now: PollTestSupport.now)
        #expect(withdrawn.open.first?.openAnswerCount == 2)
    }

    @Test func removedOwnMemberGetsNoTaskAndNewSelectedMemberStartsOpen() throws {
        let poll = try PollTestSupport.poll()
        let ballot = try PollTestSupport.ballot(poll: poll, memberID: PollTestSupport.member)
        let newcomer = UUID()
        let members: Set<UUID> = [PollTestSupport.creator, newcomer]

        let former = MovieNightPollListProjection.project(polls: [poll], ballots: [ballot],
            memberIDs: members, ownMemberID: PollTestSupport.member, now: PollTestSupport.now)
        let current = MovieNightPollListProjection.project(polls: [poll], ballots: [ballot],
            memberIDs: members, ownMemberID: newcomer, now: PollTestSupport.now)
        let noProfile = MovieNightPollListProjection.project(polls: [poll], ballots: [ballot],
            memberIDs: members, ownMemberID: nil, now: PollTestSupport.now)

        #expect(former.open.first?.openAnswerCount == 0)
        #expect(current.open.first?.openAnswerCount == 2)
        #expect(noProfile.open.first?.openAnswerCount == 0)
    }

    @Test func cancellationPastAndUnknownVersionsAreClearlySeparatedFromUpcomingOpenPolls() throws {
        let active = try PollTestSupport.poll()
        let original = try PollTestSupport.poll()
        let command = try MovieNightPollCommand.cancel(baseline: original, now: PollTestSupport.now)
        guard case .update(_, let cancelled) = command.mutation else {
            Issue.record("Cancellation must keep the poll identity")
            return
        }
        var unknown = try PollTestSupport.poll()
        unknown.schemaVersion = 99
        let members: Set<UUID> = [PollTestSupport.creator]

        let projection = MovieNightPollListProjection.project(polls: [active, cancelled, unknown], ballots: [],
            memberIDs: members, ownMemberID: PollTestSupport.creator, now: PollTestSupport.now)

        #expect(projection.open.map(\.id) == [active.id])
        #expect(projection.history.count == 2)
        #expect(projection.history.first(where: { $0.id == cancelled.id })?.statusText == "Abgebrochen")
        #expect(projection.history.first(where: { $0.id == cancelled.id })?.openAnswerCount == 0)
        #expect(projection.history.first(where: { $0.id == unknown.id })?.statusText == "Nur lesbar · unbekannte oder beschädigte Daten")
        #expect(projection.history.first(where: { $0.id == unknown.id })?.openAnswerCount == 0)

        let past = MovieNightPollListProjection.project(polls: [active], ballots: [],
            memberIDs: members, ownMemberID: PollTestSupport.creator,
            now: PollTestSupport.now.addingTimeInterval(100_000))
        #expect(past.open.isEmpty)
        #expect(past.history.first?.poll == active)
        #expect(past.history.first?.statusText == "Vergangen · offen")
    }

    @Test func ambiguousOwnCopiesCannotAppearAsAnAnsweredPoll() throws {
        let poll = try PollTestSupport.poll()
        let first = try PollTestSupport.ballot(poll: poll, memberID: PollTestSupport.member, decision: .yes)
        let conflicting = try PollTestSupport.ballot(poll: poll, memberID: PollTestSupport.member, decision: .no)

        let projection = MovieNightPollListProjection.project(polls: [poll], ballots: [first, conflicting],
            memberIDs: [PollTestSupport.member], ownMemberID: PollTestSupport.member, now: PollTestSupport.now)

        #expect(projection.open.first?.openAnswerCount == 2)
    }

    @Test func sameCreationTimeHasStableUUIDOrderAndEmptyCollectionRemainsEmpty() throws {
        let firstID = UUID(uuidString: "00000000-0000-4000-8000-000000000010")!
        let lastID = UUID(uuidString: "00000000-0000-4000-8000-000000000020")!
        let first = try PollTestSupport.poll(id: firstID)
        let last = try PollTestSupport.poll(id: lastID)
        let projection = MovieNightPollListProjection.project(polls: [last, first], ballots: [],
            memberIDs: [], ownMemberID: nil, now: PollTestSupport.now)
        let empty = MovieNightPollListProjection.project(polls: [], ballots: [],
            memberIDs: [], ownMemberID: nil, now: PollTestSupport.now)

        #expect(projection.open.map(\.id) == [firstID, lastID])
        #expect(empty.open.isEmpty)
        #expect(empty.history.isEmpty)
    }
}
