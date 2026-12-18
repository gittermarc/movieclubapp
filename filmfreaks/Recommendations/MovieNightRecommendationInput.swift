import Foundation

/// One verified picker snapshot. The host supplies the exact group's
/// response bucket and only its visible, available and selectable movies.
nonisolated struct MovieNightRecommendationInput: Sendable {
    let event: MovieNightEvent
    let members: [User]
    let responses: [MovieNightResponse]
    let source: MovieTasteSource?
    let watched: [Movie]
    let backlog: [Movie]
    let candidates: [Movie]

    /// Same comparison as MovieNightStore.response, in a single pass.
    /// A newer stale answer cannot displace a valid one. A current decline
    /// or pending answer participates before the final acceptance filter.
    var acceptedMemberIDs: Set<UUID> {
        guard !event.groupId.isEmpty, event.status != .cancelled, event.completionPayload == nil,
              event.schedulingIssue == nil, let term = try? event.termIdentity() else { return [] }
        let roster = Dictionary(grouping: members, by: \.id)
        var best: [UUID: (value: MovieNightEffectiveResponses.Value, date: Date)] = [:]
        for answer in responses where answer.eventId == event.id && roster[answer.userId]?.count == 1 {
            let value = MovieNightEffectiveResponses.project(
                term: term, hasResponse: true, decision: answer.decision,
                payload: answer.answerContextPayload, userID: answer.userId, respondedAt: answer.respondedAt
            )
            if let old = best[answer.userId],
               !MovieNightEffectiveResponses.prefers(value, at: answer.respondedAt, over: old.value, at: old.date) {
                continue
            }
            best[answer.userId] = (value, answer.respondedAt)
        }
        return Set(best.compactMap { id, entry in
            entry.value.validity == .current && entry.value.decision == .accepted ? id : nil
        })
    }

    func calculate() -> MovieNightRecommendationResult {
        let accepted = acceptedMemberIDs
        let original = candidates.map(\.id)
        guard !accepted.isEmpty, let source, source.scope.context.groupId == event.groupId,
              source.matches(members: members, watched: watched, backlog: backlog) else {
            return .init(orderedIDs: original, reasons: [:], acceptedCount: accepted.count,
                         coverage: 0, hasEvidence: false)
        }
        // Resolve reviewer identity against everyone, then narrow the votes.
        let taste = MovieTasteCalculator.calculate(source.input(), for: .subset(accepted))
        let coverage = taste.profiles.values.filter { !$0.affinities.isEmpty }.count
        guard coverage > 0, !candidates.isEmpty, Set(original).count == original.count else {
            return .init(orderedIDs: original, reasons: [:], acceptedCount: accepted.count,
                         coverage: coverage, hasEvidence: false)
        }
        let ranked = MovieBacklogRanking.make(groupID: event.groupId, backlog: backlog, watched: watched,
            ordered: candidates.map { ContentMovieItem(movie: $0) }, profile: taste)
        var reasons: [UUID: String] = [:]
        for item in ranked.items {
            if let reason = item.clubMatch?.reason { reasons[item.id] = reason }
        }
        return .init(orderedIDs: ranked.items.map(\.id), reasons: reasons,
                     acceptedCount: accepted.count, coverage: coverage, hasEvidence: ranked.hasEvidence)
    }
}

/// No voter identities, individual contributions or write permissions
/// cross back into the picker.
nonisolated struct MovieNightRecommendationResult: Equatable, Sendable {
    let orderedIDs: [UUID]
    let reasons: [UUID: String]
    let acceptedCount: Int
    let coverage: Int
    let hasEvidence: Bool
}
