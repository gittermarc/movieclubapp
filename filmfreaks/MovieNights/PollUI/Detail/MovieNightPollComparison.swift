import Foundation

/// Read-only names and decisions use current membership. Historical ballots do
/// not invent participants, and ambiguous copies stay visibly uncounted.
nonisolated struct MovieNightPollComparison: Sendable {
    let content: MovieNightDatePollContent
    let evaluation: MovieNightDatePollEvaluation?
    let members: [User]
    let decisions: [UUID: [UUID: MovieNightPollDecision]]
    let historicalMemberCount: Int
    let chronologicalOptions: [MovieNightPollDateOption]
    let counts: [UUID: MovieNightPollCount]
    let ignored: Set<UUID>
    private let names: [UUID: String]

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
        let saved = try? MovieNightDatePollEvaluation.projectWithDecisions(poll: poll, ballots: ballots,
            currentMemberIDs: current, ownMemberID: ownID)
        evaluation = saved?.evaluation
        decisions = saved?.decisions ?? [:]
        ignored = Set(evaluation?.ignoredMembers ?? [])
        counts = Dictionary(uniqueKeysWithValues: (evaluation?.options ?? []).map { ($0.option.id, $0) })
        chronologicalOptions = Self.chronological(content.options)
        names = Self.memberNames(self.members)
        historicalMemberCount = Set(ballots.filter {
            $0.groupId == poll.groupId && $0.pollID == poll.id && !current.contains($0.memberID)
        }.map(\.memberID)).count
    }

    static func chronological(_ options: [MovieNightPollDateOption]) -> [MovieNightPollDateOption] {
        options.sorted { $0.utcMinute < $1.utcMinute }
    }

    /// Identical names are disambiguated in stable UUID order. A change to a
    /// ballot or a ranking cannot move the number to a different person.
    private static func memberNames(_ users: [User]) -> [UUID: String] {
        var result: [UUID: String] = [:]
        let groups = Dictionary(grouping: users) { user in
            let name = user.name.trimmingCharacters(in: .whitespacesAndNewlines)
            return name.isEmpty ? "Mitglied" : name
        }
        var reserved = Set(groups.keys)
        for (name, group) in groups {
            guard group.count > 1 else {
                if let member = group.first { result[member.id] = name }
                continue
            }
            var number = 1
            for member in group.sorted(by: { $0.id.uuidString < $1.id.uuidString }) {
                while reserved.contains("\(name) (\(number))") { number += 1 }
                let label = "\(name) (\(number))"
                result[member.id] = label
                reserved.insert(label)
                number += 1
            }
        }
        return result
    }

    func displayName(_ member: User) -> String { names[member.id] ?? member.name }

    func savedLabel(memberID: UUID, optionID: UUID) -> String {
        guard evaluation != nil else { return "Nicht auswertbar" }
        if ignored.contains(memberID) { return "Nicht gewertet · als offen gezählt" }
        return Self.label(decision(memberID: memberID, optionID: optionID))
    }

    static func savedTotals(_ count: MovieNightPollCount) -> String {
        "\(count.yes) Ja · \(count.maybe) Vielleicht · \(count.no) Nein · \(count.open) offen"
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

    func times(in deviceTimeZone: TimeZone) -> MovieNightPollTimes {
        MovieNightPollTimes(content: content, deviceTimeZone: deviceTimeZone)
    }
}
