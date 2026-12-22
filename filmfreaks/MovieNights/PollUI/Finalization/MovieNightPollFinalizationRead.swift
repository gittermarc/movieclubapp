import Foundation

/// The displayed date comparison has one explicit read boundary. List
/// updates check the input only and never replace the displayed ranking.
nonisolated struct MovieNightPollFinalizationRead: Sendable {
    let poll: MovieNightPoll
    let readAt: Date
    let comparison: MovieNightPollComparison?
    private let memberIDs: Set<UUID>
    private let names: [UUID: String]
    private let votes: MovieNightPollReviewedVotes

    init(poll: MovieNightPoll, ballots: [MovieNightPollBallot], users: [User], actorID: UUID?, readAt: Date) {
        self.poll = poll
        self.readAt = readAt
        let roster = Self.roster(users)
        names = roster
        let ids = Set(roster.keys)
        memberIDs = ids
        votes = MovieNightPollReviewedVotes(poll: poll, ballots: ballots, members: ids)
        comparison = try? MovieNightPollComparison(poll: poll, ballots: ballots, members: users, ownID: actorID)
    }

    func matches(ballots: [MovieNightPollBallot]) -> Bool {
        votes == MovieNightPollReviewedVotes(poll: poll, ballots: ballots, members: memberIDs)
    }

    func matches(users: [User]) -> Bool { names == Self.roster(users) }

    func matches(plan: MovieNightPollFinalizationPlan) -> Bool {
        plan.baseline == poll && !plan.isFilm && plan.evaluation == comparison?.evaluation
            && Set(plan.memberIDs) == memberIDs && matches(ballots: plan.ballots)
    }

    private static func roster(_ users: [User]) -> [UUID: String] {
        Dictionary(users.map { ($0.id, $0.name) }, uniquingKeysWith: { first, _ in first })
    }
}
