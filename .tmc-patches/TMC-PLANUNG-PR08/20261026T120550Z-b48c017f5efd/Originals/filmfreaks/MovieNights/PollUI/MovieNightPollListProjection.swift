import Foundation

nonisolated struct MovieNightPollListItem: Identifiable, Equatable, Sendable {
    var id: UUID { poll.id }
    let poll: MovieNightPoll
    let openAnswerCount: Int
    let statusText: String
}

/// Pure grouping over the same Poll domain. No Home event or result selection.
nonisolated struct MovieNightPollListProjection: Equatable, Sendable {
    let open: [MovieNightPollListItem]
    let history: [MovieNightPollListItem]

    static func project(polls: [MovieNightPoll], ballots: [MovieNightPollBallot],
                        memberIDs: Set<UUID>, ownMemberID: UUID?, now: Date) -> Self {
        var open: [MovieNightPollListItem] = []
        var history: [MovieNightPollListItem] = []
        let sorted = polls.sorted {
            if $0.createdAt != $1.createdAt { return $0.createdAt > $1.createdAt }
            return $0.id.uuidString < $1.id.uuidString
        }
        for poll in sorted {
            // This surface is the date-poll flow from PR 05/06. Supported film
            // polls stay in the shared domain until their PR-08 surface exists.
            if poll.issue == nil, (try? poll.kind()) == .film { continue }
            guard poll.issue == nil, let status = try? poll.status(),
                  let content = try? poll.dateContent() else {
                history.append(.init(poll: poll, openAnswerCount: 0, statusText: "Nur lesbar · unbekannte oder beschädigte Daten"))
                continue
            }
            let evaluation = try? MovieNightDatePollEvaluation.project(poll: poll, ballots: ballots,
                currentMemberIDs: memberIDs, ownMemberID: ownMemberID)
            let canAnswer = ownMemberID.map { memberIDs.contains($0) } == true && status == .open
            let unanswered = canAnswer ? (evaluation?.options.filter { $0.ownDecision == nil }.count ?? content.options.count) : 0
            let isPast = content.options.allSatisfy { $0.startDate <= now }
            let statusText: String
            switch status {
            case .open: statusText = isPast ? "Vergangen · offen" : "Offen"
            case .cancelled: statusText = "Abgebrochen"
            case .claimed: statusText = "Ergebnis gewählt · Übernahme ausstehend"
            case .resolved: statusText = "Ausgewertet · Filmabend festgelegt"
            }
            let item = MovieNightPollListItem(poll: poll, openAnswerCount: unanswered, statusText: statusText)
            if status == .open && !isPast { open.append(item) }
            else { history.append(item) }
        }
        return .init(open: open, history: history)
    }
}
