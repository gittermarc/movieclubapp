import Foundation

/// The caller supplies the filtered rows in their ordinary library order.
/// The two unfiltered lists belong to the same snapshot as the taste source.
nonisolated enum MovieBacklogRanking {
    static func make(source: MovieTasteSource?, backlog: [Movie], watched: [Movie],
                     ordered: [ContentMovieItem]) -> (items: [ContentMovieItem], hasEvidence: Bool) {
        guard let source, !ordered.isEmpty else { return (ordered, false) }
        return make(groupID: source.scope.context.groupId, backlog: backlog, watched: watched, ordered: ordered,
                    profile: MovieTasteCalculator.calculate(source.input(), for: .club))
    }

    /// The library builds the profile lazily. The night picker already has
    /// the subset profile for its coverage count. Both use the same local order.
    static func make(groupID: String?, backlog: [Movie], watched: [Movie], ordered: [ContentMovieItem],
                     profile: @autoclosure () -> MovieTasteResult) -> (items: [ContentMovieItem], hasEvidence: Bool) {
        let eligible = eligibleOffsets(backlog: backlog, watched: watched, groupID: groupID)
        var offsets: [UUID: Int] = [:]
        var candidates: [MovieLocalCandidate] = []
        for (index, item) in ordered.enumerated() {
            guard let raw = eligible[item.id], backlog[raw] == item.movie else { continue }
            offsets[item.id] = index
            candidates.append(MovieLocalCandidate(item.movie))
        }
        guard !candidates.isEmpty else { return (ordered, false) }

        let taste = profile()
        guard taste.scope.context.groupId == groupID, !taste.features.isEmpty else { return (ordered, false) }
        let ranker = MovieRecommendationRanker(taste: taste, mode: .standard)
        var reasons = MovieBacklogReasons(taste: taste)
        var items = ordered
        var positive: [Int] = []
        var negative: [Int] = []
        for result in ranker.local(candidates) {
            guard let index = offsets[result.id], let score = result.score, score.isFinite else { continue }
            let item = ordered[index]
            let match = MovieBacklogMatch(score: score, reason: reasons.reason(for: result, movie: item.movie))
            items[index] = ContentMovieItem(movie: item.movie, ownRatingStatus: item.ownRatingStatus,
                                            clubMatch: match)
            if score > 0 { positive.append(index) }
            if score < 0 { negative.append(index) }
        }

        // PR03 preserves input order on ties. Merge unknown, ineligible and
        // measured zero rows by their original index, without another sort.
        guard !positive.isEmpty || !negative.isEmpty else { return (items, false) }
        let neutral = items.indices.filter { (items[$0].clubMatch?.score ?? 0) == 0 }
        return ((positive + neutral + negative).map { items[$0] }, true)
    }

    private static func eligibleOffsets(backlog: [Movie], watched: [Movie], groupID: String?) -> [UUID: Int] {
        let group = RatingDraftKey.canonicalGroupId(groupID)
        var seen = Set(watched.map(\.id))
        var offsets: [UUID: Int] = [:]
        for (index, movie) in backlog.enumerated() {
            // Even a foreign row hidden by search makes a repeated UUID ambiguous.
            guard seen.insert(movie.id).inserted else {
                offsets.removeValue(forKey: movie.id)
                continue
            }
            let origin = RatingDraftKey.canonicalGroupId(movie.groupId)
            guard origin == nil || origin == group else { continue }
            offsets[movie.id] = index
        }
        return offsets
    }
}
