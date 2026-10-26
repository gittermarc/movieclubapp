import Foundation

nonisolated struct MovieNightFilmPollCount: Codable, Equatable, Sendable {
    let option: MovieNightPollFilmOption
    let votes: Int
    let ownFavorite: Bool
    let availability: MovieNightFilmPollCandidateAvailability
    var isSelectable: Bool { availability == .available }
}

nonisolated struct MovieNightFilmPollEvaluation: Codable, Equatable, Sendable {
    let pollID: UUID
    let groupID: String
    let contentRevision: UUID
    let options: [MovieNightFilmPollCount]
    let respondedMemberIDs: [UUID]
    let openMemberIDs: [UUID]
    let withdrawnMemberIDs: [UUID]
    let ownState: MovieNightFilmPollBallotState?
    let ownFavoriteOptionIDs: [UUID]
    let leadingSelectableOptionIDs: [UUID]
    let usedBallotRevisions: [MovieNightPollUsedRevision]
    let ignoredMembers: [UUID]

    static func project(poll: MovieNightPoll, ballots: [MovieNightPollBallot],
                        currentMemberIDs: Set<UUID>, ownMemberID: UUID?,
                        candidates: MovieNightFilmPollCandidates) throws -> Self {
        try poll.validate()
        let content = try poll.filmContent()
        guard candidates.groupID == poll.groupId else { throw MovieNightPollError.invalidContext }
        var byMember: [UUID: [MovieNightPollBallot]] = [:]
        for ballot in ballots where ballot.groupId == poll.groupId && ballot.pollID == poll.id &&
            currentMemberIDs.contains(ballot.memberID) {
            if !(byMember[ballot.memberID] ?? []).contains(ballot) {
                byMember[ballot.memberID, default: []].append(ballot)
            }
        }
        var submitted: [UUID: Set<UUID>] = [:]
        var withdrawn: [UUID] = []
        var used: [MovieNightPollUsedRevision] = []
        var ignored: [UUID] = []
        var ownState: MovieNightFilmPollBallotState?
        for member in currentMemberIDs.sorted(by: { $0.uuidString < $1.uuidString }) {
            guard let copies = byMember[member] else { continue }
            guard copies.count == 1, let ballot = copies.first,
                  let response = try? ballot.filmContent(for: poll) else { ignored.append(member); continue }
            used.append(.init(memberID: member, revision: ballot.revision))
            if member == ownMemberID { ownState = response.state }
            switch response.state {
            case .submitted: submitted[member] = Set(response.favoriteOptionIDs)
            case .withdrawn: withdrawn.append(member)
            }
        }
        let own = ownMemberID.flatMap { submitted[$0] } ?? []
        let originalOrder = Dictionary(uniqueKeysWithValues: content.options.enumerated().map { ($0.element.id, $0.offset) })
        var counts = content.options.map { option in
            MovieNightFilmPollCount(option: option,
                votes: submitted.values.reduce(0) { $0 + ($1.contains(option.id) ? 1 : 0) },
                ownFavorite: own.contains(option.id), availability: candidates.availability(movieID: option.movieRef.movieId))
        }
        counts.sort {
            if $0.votes != $1.votes { return $0.votes > $1.votes }
            let first = originalOrder[$0.option.id] ?? Int.max
            let second = originalOrder[$1.option.id] ?? Int.max
            if first != second { return first < second }
            return $0.option.id.uuidString < $1.option.id.uuidString
        }
        let selectable = counts.filter(\.isSelectable)
        let maximum = selectable.first?.votes
        let leaders = selectable.filter { $0.votes == maximum }.map { $0.option.id }
        let responded = Set(submitted.keys)
        return .init(pollID: poll.id, groupID: poll.groupId, contentRevision: content.contentRevision,
            options: counts, respondedMemberIDs: responded.sorted { $0.uuidString < $1.uuidString },
            openMemberIDs: currentMemberIDs.subtracting(responded).sorted { $0.uuidString < $1.uuidString },
            withdrawnMemberIDs: withdrawn, ownState: ownState,
            ownFavoriteOptionIDs: content.options.filter { own.contains($0.id) }.map(\.id),
            leadingSelectableOptionIDs: leaders, usedBallotRevisions: used, ignoredMembers: ignored)
    }
}
