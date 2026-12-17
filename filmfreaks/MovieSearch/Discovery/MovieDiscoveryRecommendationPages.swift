import Foundation

nonisolated extension TMDbMovieResult {
    var isValidDiscoveryCandidate: Bool {
        id > 0 && !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && vote_average.isFinite
    }
}

/// One serial request at a time. Count raw page slots, including duplicates
/// and malformed entries, before projecting anything for a subscriber.
nonisolated struct MovieDiscoveryRecommendationPages {
    private var rawCount = 0
    private var indices: [Int: Int] = [:]
    private var results: [TMDbMovieResult] = []
    private var origins: [MovieDiscoveryOrigin] = []
    private var repeatedTitles: [MovieDiscoveryTitleVariant] = []
    private(set) var incomplete = false

    var hasBudget: Bool { rawCount < MovieDiscoveryResponse.recommendationBudget }
    var needsSimilar: Bool { rawCount == 0 && !incomplete }

    mutating func recordFailure() { incomplete = true }

    mutating func append(_ page: TMDbSearchResponse, seed: Int, source: MovieDiscoveryOrigin.Source) {
        let remaining = MovieDiscoveryResponse.recommendationBudget - rawCount
        rawCount += min(remaining, page.results.count)
        let validCount = page.results.isEmpty
            ? page.total_results == 0 && (page.total_pages == 0 || page.total_pages == 1)
            : page.total_results >= page.results.count && page.total_pages > 0
        guard page.page == 1, validCount else {
            recordFailure()
            return
        }

        var seenOnPage = Set<Int>()
        for (offset, candidate) in page.results.prefix(remaining).enumerated() {
            guard candidate.isValidDiscoveryCandidate, candidate.id != seed else { continue }
            if let index = indices[candidate.id] {
                // A repeat on the same page can reveal a different membership
                // key even though it does not contribute another origin.
                repeatedTitles.append(MovieDiscoveryTitleVariant(movieID: candidate.id,
                    title: candidate.title, releaseDate: candidate.release_date))
                discardConflictingGenres(at: index, other: candidate)
            } else {
                indices[candidate.id] = results.count
                results.append(candidate)
            }
            guard seenOnPage.insert(candidate.id).inserted else { continue }
            origins.append(MovieDiscoveryOrigin(movieID: candidate.id, seedID: seed,
                                                source: source, position: offset + 1))
        }
        if !page.results.isEmpty && seenOnPage.isEmpty { recordFailure() }
    }

    /// Keep the first presentation, never union genre claims across replies.
    private mutating func discardConflictingGenres(at index: Int, other: TMDbMovieResult) {
        let first = results[index]
        guard let genres = first.genre_ids, let more = other.genre_ids,
              Set(genres) != Set(more) else { return }
        results[index] = TMDbMovieResult(id: first.id, title: first.title, release_date: first.release_date,
            vote_average: first.vote_average, poster_path: first.poster_path, backdrop_path: first.backdrop_path)
    }

    func response(seedIDs: [Int], at date: Date) throws -> MovieDiscoveryResponse {
        if incomplete && results.isEmpty { throw TMDbError.requestFailed }
        return MovieDiscoveryResponse(kind: .personalizedRecommendations, results: results,
            generatedAt: date, seedIDs: seedIDs, origins: origins, titleVariants: repeatedTitles)
    }
}
