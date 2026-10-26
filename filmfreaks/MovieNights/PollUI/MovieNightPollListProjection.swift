import Foundation

nonisolated enum MovieNightPollKindFilter: String, CaseIterable, Identifiable, Sendable {
    case all, dates, films, unreadable
    var id: Self { self }
    var title: String {
        switch self {
        case .all: return "Alle"
        case .dates: return "Termine"
        case .films: return "Filme"
        case .unreadable: return "Nur lesbar"
        }
    }
}

nonisolated struct MovieNightPollListItem: Identifiable, Equatable, Sendable {
    var id: UUID { poll.id }
    let poll: MovieNightPoll
    let openAnswerCount: Int
    let statusText: String
    var kind: MovieNightPollKind? { try? poll.kind() }
    var ownAnswerText: String? = nil
}

/// Pure grouping over the same Poll domain. No Home event or result selection.
nonisolated struct MovieNightPollListProjection: Equatable, Sendable {
    let open: [MovieNightPollListItem]
    let history: [MovieNightPollListItem]

    static func project(polls: [MovieNightPoll], ballots: [MovieNightPollBallot],
                        memberIDs: Set<UUID>, ownMemberID: UUID?, now: Date,
                        events: [MovieNightEvent] = [], candidates: MovieNightFilmPollCandidates? = nil,
                        filter: MovieNightPollKindFilter = .all) -> Self {
        var open: [MovieNightPollListItem] = []
        var history: [MovieNightPollListItem] = []
        let sorted = polls.sorted {
            if $0.createdAt != $1.createdAt { return $0.createdAt > $1.createdAt }
            return $0.id.uuidString < $1.id.uuidString
        }
        for poll in sorted {
            let kind = try? poll.kind()
            let readable = poll.issue == nil && kind != nil
            if filter == .dates && (!readable || kind != .date) { continue }
            if filter == .films && (!readable || kind != .film) { continue }
            if filter == .unreadable && readable { continue }
            if readable, kind == .film {
                let item = filmItem(poll: poll, ballots: ballots, events: events,
                    candidates: candidates, memberIDs: memberIDs, ownMemberID: ownMemberID)
                if item.isOpen { open.append(item.value) } else { history.append(item.value) }
                continue
            }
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

    private static func filmItem(poll: MovieNightPoll, ballots: [MovieNightPollBallot],
                                 events: [MovieNightEvent], candidates: MovieNightFilmPollCandidates?,
                                 memberIDs: Set<UUID>, ownMemberID: UUID?) -> (value: MovieNightPollListItem, isOpen: Bool) {
        let targets = events.filter { $0.id == poll.resultEventID && $0.groupId == poll.groupId }
        let target = targets.count == 1 ? targets.first : nil
        let activeTarget = (try? MovieNightFilmPollEventEligibility.validate(poll, event: target,
            actorID: poll.creatorID, creating: false)) != nil
        let status = try? poll.status()
        let evaluation = candidates.flatMap {
            try? MovieNightFilmPollEvaluation.project(poll: poll, ballots: ballots,
                currentMemberIDs: memberIDs, ownMemberID: ownMemberID, candidates: $0)
        }
        let statusText: String
        if status == .cancelled { statusText = "Abgebrochen" }
        else if target == nil { statusText = "Zielabend nicht mehr verfügbar · Historie" }
        else if !activeTarget { statusText = "Zielabend beendet oder gesperrt · Historie" }
        else if status == .open { statusText = "Offen" }
        else { statusText = "Beendet · Historie" }
        let ownText: String?
        if ownMemberID == nil { ownText = nil }
        else if evaluation?.ownState == .submitted {
            let count = evaluation?.ownFavoriteOptionIDs.count ?? 0
            ownText = count == 0 ? "Deine Antwort: Keine Favoriten" : "Deine Favoriten: \(count)"
        } else if evaluation?.ownState == .withdrawn { ownText = "Deine Antwort ist zurückgenommen · offen" }
        else { ownText = "Noch nicht abgestimmt." }
        return (.init(poll: poll, openAnswerCount: 0, statusText: statusText, ownAnswerText: ownText),
            status == .open && activeTarget)
    }
}
