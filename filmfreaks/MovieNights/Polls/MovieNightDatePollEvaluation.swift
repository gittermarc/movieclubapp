import Foundation

nonisolated struct MovieNightPollCount: Codable, Equatable, Sendable {
    let option: MovieNightPollDateOption
    let yes: Int
    let maybe: Int
    let no: Int
    let open: Int
    let ownDecision: MovieNightPollDecision?
    /// Competition rank: equivalent approval/maybe counts retain the same rank.
    /// The instant and stable ID only make their presentation order deterministic.
    let rank: Int
    let isTied: Bool
}

nonisolated struct MovieNightPollUsedRevision: Codable, Equatable, Sendable {
    let memberID: UUID
    let revision: UUID
}

nonisolated struct MovieNightDatePollEvaluation: Codable, Equatable, Sendable {
    let pollID: UUID
    let groupID: String
    let contentRevision: UUID
    let options: [MovieNightPollCount]
    let usedBallotRevisions: [MovieNightPollUsedRevision]
    let ignoredMembers: [UUID]

    static func project(poll: MovieNightPoll, ballots: [MovieNightPollBallot],
                        currentMemberIDs: Set<UUID>, ownMemberID: UUID?) throws -> Self {
        try projectWithDecisions(poll: poll, ballots: ballots, currentMemberIDs: currentMemberIDs,
            ownMemberID: ownMemberID).evaluation
    }

    /// The UI also needs the decisions behind each count. Return them from
    /// the very same validation pass, outside the codable frozen result.
    static func projectWithDecisions(poll: MovieNightPoll, ballots: [MovieNightPollBallot],
                           currentMemberIDs: Set<UUID>, ownMemberID: UUID?) throws
        -> (evaluation: Self, decisions: [UUID: [UUID: MovieNightPollDecision]]) {
        try poll.validate()
        let content = try poll.dateContent()
        var byMember: [UUID: [MovieNightPollBallot]] = [:]
        for ballot in ballots where ballot.groupId == poll.groupId && ballot.pollID == poll.id &&
            currentMemberIDs.contains(ballot.memberID) {
            byMember[ballot.memberID, default: []].append(ballot)
        }
        var answers: [UUID: [UUID: MovieNightPollDecision]] = [:]
        var used: [MovieNightPollUsedRevision] = []
        var ignored: [UUID] = []
        for member in currentMemberIDs.sorted(by: { $0.uuidString < $1.uuidString }) {
            guard let candidates = byMember[member] else { continue }
            // Conflicting copies are not combined or chosen by device time.
            let unique = candidates.reduce(into: [MovieNightPollBallot]()) { result, ballot in
                if !result.contains(ballot) { result.append(ballot) }
            }
            guard unique.count == 1, let ballot = unique.first,
                  let own = try? ballot.dateContent(for: poll) else { ignored.append(member); continue }
            var memberAnswers: [UUID: MovieNightPollDecision] = [:]
            for answer in own.answers { memberAnswers[answer.optionID] = answer.decision }
            answers[member] = memberAnswers
            used.append(.init(memberID: member, revision: ballot.revision))
        }
        var totals: [(option: MovieNightPollDateOption, yes: Int, maybe: Int, no: Int)] = []
        for option in content.options {
            var yes = 0; var maybe = 0; var no = 0
            for memberAnswers in answers.values {
                switch memberAnswers[option.id] {
                case .yes: yes += 1
                case .maybe: maybe += 1
                case .no: no += 1
                case nil: break
                }
            }
            totals.append((option, yes, maybe, no))
        }
        totals.sort {
            if $0.yes != $1.yes { return $0.yes > $1.yes }
            if $0.maybe != $1.maybe { return $0.maybe > $1.maybe }
            if $0.option.utcMinute != $1.option.utcMinute { return $0.option.utcMinute < $1.option.utcMinute }
            return $0.option.id.uuidString < $1.option.id.uuidString
        }
        var result: [MovieNightPollCount] = []
        var rank = 1
        for (index, total) in totals.enumerated() {
            if index > 0, total.yes != totals[index - 1].yes || total.maybe != totals[index - 1].maybe { rank = index + 1 }
            let tied = totals.contains { $0.option.id != total.option.id && $0.yes == total.yes && $0.maybe == total.maybe }
            let decision = ownMemberID.flatMap { answers[$0]?[total.option.id] }
            result.append(.init(option: total.option, yes: total.yes, maybe: total.maybe, no: total.no,
                open: currentMemberIDs.count - total.yes - total.maybe - total.no,
                ownDecision: decision, rank: rank, isTied: tied))
        }
        let evaluation = Self(pollID: poll.id, groupID: poll.groupId, contentRevision: content.contentRevision,
            options: result, usedBallotRevisions: used, ignoredMembers: ignored)
        return (evaluation, answers)
    }
}
