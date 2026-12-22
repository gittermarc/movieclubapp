import Foundation

/// A temporary read fence, not part of the persisted plan. Two submissions
/// with the same counts need not be the same members' choices. Duplicate
/// deliveries and reorderings alone do not invalidate a review.
nonisolated struct MovieNightPollReviewedVotes: Equatable, Sendable {
    private let byMember: [UUID: [MovieNightPollBallot]]

    init(poll: MovieNightPoll, ballots: [MovieNightPollBallot], members: Set<UUID>) {
        var relevant: [UUID: [MovieNightPollBallot]] = [:]
        for ballot in ballots where ballot.groupId == poll.groupId && ballot.pollID == poll.id
            && members.contains(ballot.memberID) {
            if relevant[ballot.memberID]?.contains(ballot) != true {
                relevant[ballot.memberID, default: []].append(ballot)
            }
        }
        byMember = relevant
    }

    static func == (lhs: Self, rhs: Self) -> Bool {
        guard lhs.byMember.keys == rhs.byMember.keys else { return false }
        for (member, ballotSet) in lhs.byMember {
            guard let others = rhs.byMember[member], ballotSet.count == others.count,
                  ballotSet.allSatisfy({ others.contains($0) }) else { return false }
        }
        return true
    }
}

nonisolated extension MovieNightPollFinalizationPlan {
    func matchesReviewedDateVotes(_ current: [MovieNightPollBallot]) -> Bool {
        let ids = Set(memberIDs)
        return MovieNightPollReviewedVotes(poll: baseline, ballots: ballots, members: ids)
            == MovieNightPollReviewedVotes(poll: baseline, ballots: current, members: ids)
    }
}
