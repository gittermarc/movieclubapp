import Foundation

/// Names and presentation over PR-07's single counting implementation.
nonisolated struct MovieNightFilmPollComparison {
    let content: MovieNightFilmPollContent
    let evaluation: MovieNightFilmPollEvaluation
    let members: [User]
    let answersByMemberID: [UUID: MovieNightFilmPollBallotContent]

    init(poll: MovieNightPoll, ballots: [MovieNightPollBallot], members: [User],
         ownID: UUID?, candidates: MovieNightFilmPollCandidates) throws {
        content = try poll.filmContent()
        var seen: Set<UUID> = []
        self.members = members.filter { seen.insert($0.id).inserted }.sorted {
            let order = $0.name.localizedStandardCompare($1.name)
            return order == .orderedSame ? $0.id.uuidString < $1.id.uuidString : order == .orderedAscending
        }
        evaluation = try MovieNightFilmPollEvaluation.project(poll: poll, ballots: ballots,
            currentMemberIDs: Set(self.members.map(\.id)), ownMemberID: ownID, candidates: candidates)
        var answers: [UUID: MovieNightFilmPollBallotContent] = [:]
        for used in evaluation.usedBallotRevisions {
            if let ballot = ballots.first(where: {
                $0.groupId == poll.groupId && $0.pollID == poll.id && $0.memberID == used.memberID && $0.revision == used.revision
            }), let answer = try? ballot.filmContent(for: poll) { answers[used.memberID] = answer }
        }
        answersByMemberID = answers
    }

    var leaderSummary: String {
        let ids = Set(evaluation.leadingSelectableOptionIDs)
        let leaders = evaluation.options.filter { ids.contains($0.option.id) }
        guard let first = leaders.first else { return "Zurzeit ist kein Kandidat für eine Auswahl verfügbar." }
        guard first.votes > 0 else { return "Noch keine Favoritenstimmen für verfügbare Filme." }
        let titles = leaders.map { Self.movieLabel($0.option.movieRef) }.joined(separator: ", ")
        return leaders.count == 1 ? "Derzeit führend: \(titles) · \(first.votes) Stimmen"
            : "Gleichstand: \(titles) · jeweils \(first.votes) Stimmen"
    }

    func answerSummary(memberID: UUID) -> String {
        guard let answer = answersByMemberID[memberID] else {
            return evaluation.ignoredMembers.contains(memberID) ? "Antwort nicht lesbar oder mehrdeutig · als offen gezählt" : "Noch nicht abgestimmt"
        }
        if answer.state == .withdrawn { return "Antwort zurückgenommen · offen" }
        if answer.favoriteOptionIDs.isEmpty { return "Keine Favoriten · geantwortet" }
        let ids = Set(answer.favoriteOptionIDs)
        return content.options.filter { ids.contains($0.id) }.map { Self.movieLabel($0.movieRef) }.joined(separator: ", ")
    }

    static func movieLabel(_ ref: MovieNightMovieRef) -> String {
        ref.year.isEmpty ? ref.title : "\(ref.title) (\(ref.year))"
    }

    static func availabilityReason(_ value: MovieNightFilmPollCandidateAvailability) -> String? {
        switch value {
        case .available: return nil
        case .watched: return "Bereits gesehen · nicht mehr wählbar. Bisherige Stimmen bleiben erhalten."
        case .outsideGroup: return "Nicht im Backlog dieser Gruppe · nicht mehr wählbar. Bisherige Stimmen bleiben erhalten."
        case .removed: return "Film nicht mehr verfügbar · nicht mehr wählbar. Bisherige Stimmen bleiben erhalten."
        }
    }
}
