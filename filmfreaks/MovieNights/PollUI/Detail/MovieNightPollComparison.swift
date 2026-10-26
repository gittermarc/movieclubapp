import Foundation

/// Read-only names and decisions use current membership. Historical ballots do
/// not invent participants, and ambiguous copies stay visibly uncounted.
nonisolated struct MovieNightPollComparison {
    let content: MovieNightDatePollContent
    let evaluation: MovieNightDatePollEvaluation?
    let members: [User]
    let decisions: [UUID: [UUID: MovieNightPollDecision]]
    let historicalMemberCount: Int

    init(poll: MovieNightPoll, ballots: [MovieNightPollBallot], members: [User], ownID: UUID?) throws {
        content = try poll.dateContent()
        var uniqueMembers: [User] = []
        var seen: Set<UUID> = []
        for member in members where seen.insert(member.id).inserted { uniqueMembers.append(member) }
        self.members = uniqueMembers.sorted {
            let order = $0.name.localizedStandardCompare($1.name)
            return order == .orderedSame ? $0.id.uuidString < $1.id.uuidString : order == .orderedAscending
        }
        let current = Set(uniqueMembers.map(\.id))
        evaluation = try? MovieNightDatePollEvaluation.project(poll: poll, ballots: ballots,
            currentMemberIDs: current, ownMemberID: ownID)
        var parsed: [UUID: [UUID: MovieNightPollDecision]] = [:]
        for member in uniqueMembers {
            var copies: [MovieNightPollBallot] = []
            for ballot in ballots where ballot.groupId == poll.groupId && ballot.pollID == poll.id && ballot.memberID == member.id {
                if !copies.contains(ballot) { copies.append(ballot) }
            }
            guard copies.count == 1, let ballot = copies.first,
                  let value = try? ballot.dateContent(for: poll) else { continue }
            parsed[member.id] = Dictionary(uniqueKeysWithValues: value.answers.map { ($0.optionID, $0.decision) })
        }
        decisions = parsed
        historicalMemberCount = Set(ballots.filter {
            $0.groupId == poll.groupId && $0.pollID == poll.id && !current.contains($0.memberID)
        }.map(\.memberID)).count
    }

    func decision(memberID: UUID, optionID: UUID) -> MovieNightPollDecision? { decisions[memberID]?[optionID] }

    static func label(_ decision: MovieNightPollDecision?) -> String {
        switch decision {
        case .yes: return "Passt"
        case .maybe: return "Vielleicht"
        case .no: return "Passt nicht"
        case nil: return "Offen"
        }
    }

    static func summary(_ count: MovieNightPollCount) -> String {
        "\(count.yes) passen · \(count.maybe) vielleicht · \(count.no) passen nicht · \(count.open) offen"
    }

    static func dateLabel(_ option: MovieNightPollDateOption) -> String {
        let date = option.startDate
        let label = date.formatted(.dateTime.weekday(.wide).day().month(.wide).year().hour().minute())
        let zone = TimeZone.current.abbreviation(for: date) ?? TimeZone.current.identifier
        return "\(label) \(zone)"
    }
}
