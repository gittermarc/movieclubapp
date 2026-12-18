//
//  MovieDiscoverySeedBuilder.swift
//  filmfreaks
//

import Foundation

/// Consumer-local snapshot of the ordered recommendation calls. Keep the
/// names aligned with the IDs without retaining full movies or ratings.
nonisolated struct MovieDiscoverySeedPlan: Equatable, Sendable {
    static let capacity = 3
    static let empty = MovieDiscoverySeedPlan(ordered: [])

    let ids: [Int]
    let titles: [String]

    init(watched: [Movie]) {
        self.init(ordered: MovieDiscoverySeedBuilder.seedMovies(from: watched))
    }

    /// Keep only the public comparison key while the next selection is read.
    init(removingTitlesFrom plan: Self) {
        ids = plan.ids
        titles = Array(repeating: "", count: ids.count)
    }

    /// Both perspectives use the same public limit and preserve the order
    /// established by their own selection rule. An empty plan stays empty.
    init(ordered: [Movie]) {
        var ids: [Int] = []
        var titles: [String] = []
        for movie in ordered {
            guard let id = movie.tmdbId, id > 0, !ids.contains(id) else { continue }
            ids.append(id)
            titles.append(movie.title)
            if ids.count == Self.capacity { break }
        }
        self.ids = ids
        self.titles = titles
    }
}

nonisolated enum MovieDiscoverySeedBuilder {
    static func seedMovies(from watched: [Movie], limit: Int = 5) -> [Movie] {
        guard limit > 0 else { return [] }
        let count = min(limit, 5)
        // Invalid IDs must not displace a valid recent or highly rated movie.
        let candidates = watched.filter { ($0.tmdbId ?? 0) > 0 }
        guard !candidates.isEmpty else { return [] }

        let recentSorted = candidates.sorted {
            ($0.watchedDate ?? .distantPast) > ($1.watchedDate ?? .distantPast)
        }
        let recentSeeds = Array(recentSorted.prefix(3))

        let ratedSeeds = candidates
            .compactMap { movie -> (Movie, Double)? in
                guard let rating = ownRatingBestEffort(for: movie) else { return nil }
                return (movie, rating)
            }
            .sorted { lhs, rhs in
                if lhs.1 == rhs.1 {
                    return (lhs.0.watchedDate ?? .distantPast) > (rhs.0.watchedDate ?? .distantPast)
                }
                return lhs.1 > rhs.1
            }
            .map(\.0)

        var mixed: [Movie] = []
        var seenTMDbIds = Set<Int>()

        func add(_ movie: Movie) {
            guard mixed.count < count, let id = movie.tmdbId, seenTMDbIds.insert(id).inserted else { return }
            mixed.append(movie)
        }

        let maxCount = max(recentSeeds.count, ratedSeeds.count)
        for index in 0..<maxCount {
            if index < recentSeeds.count { add(recentSeeds[index]) }
            if index < ratedSeeds.count { add(ratedSeeds[index]) }
            if mixed.count == count { break }
        }

        if mixed.count < count {
            for movie in recentSorted {
                add(movie)
                if mixed.count == count { break }
            }
        }

        return mixed
    }

    private static func ownRatingBestEffort(for movie: Movie) -> Double? {
        // Prefer the group's fazit, then equally weighted reviewer criteria means.
        // Text-only contributions remain eligible as recent seeds, never as a zero score.
        movie.averageFazit ?? movie.averageRating
    }
}
