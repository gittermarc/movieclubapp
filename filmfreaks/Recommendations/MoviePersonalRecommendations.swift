import Foundation

/// One local snapshot for the public plan and the private ranking. No
/// membership information is part of the transport derived from the plan.
nonisolated struct MoviePersonalRecommendations: Sendable {
    static let minimumScore = 7.0
    let input: MovieTasteInput
    let plan: MovieDiscoverySeedPlan

    init?(memberID: UUID, input: MovieTasteInput, watched: [Movie]) {
        guard input.memberIDs == [memberID] else { return nil }
        self.input = input
        var best: [Candidate] = []
        for movie in watched {
            guard let tmdbID = movie.tmdbId, tmdbID > 0,
                  let score = input.films[movie.id]?.contributions[memberID]?.value,
                  score >= Self.minimumScore, score <= 10 else { continue }
            let candidate = Candidate(movie: movie, tmdbID: tmdbID, score: score)
            if let existing = best.firstIndex(where: { $0.tmdbID == tmdbID }) {
                guard candidate.precedes(best[existing]) else { continue }
                best.remove(at: existing)
            }
            // Keep at most three distinct IDs. A stronger copy of a film
            // already seen must move its local title with it.
            let position = best.firstIndex(where: { candidate.precedes($0) }) ?? best.count
            guard position < MovieDiscoverySeedPlan.capacity else { continue }
            best.insert(candidate, at: position)
            if best.count > MovieDiscoverySeedPlan.capacity { best.removeLast() }
        }
        plan = MovieDiscoverySeedPlan(ordered: best.map(\.movie))
    }

    nonisolated private struct Candidate {
        let movie: Movie
        let tmdbID: Int
        let score: Double

        func precedes(_ other: Self) -> Bool {
            if score != other.score { return score > other.score }
            switch (movie.watchedDate, other.movie.watchedDate) {
            case let (left?, right?) where left != right: return left > right
            case (_?, nil): return true
            case (nil, _?): return false
            default: break
            }
            if tmdbID != other.tmdbID { return tmdbID < other.tmdbID }
            return movie.id.uuidString < other.movie.id.uuidString
        }
    }
}
