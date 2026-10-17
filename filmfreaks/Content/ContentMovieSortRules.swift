import Foundation

/// One total ordering for both the detached snapshot and focused sorting tests.
/// Missing values always follow real values, independently of direction.
nonisolated enum ContentMovieSortRules {
    static func isOrderedBefore(
        _ lhs: Movie, _ rhs: Movie, mode: MovieListMode, sort: MovieSortOption,
        ratingDisplayMode: RatingDisplayMode, showTMDbRatingsInLists: Bool
    ) -> Bool {
        let order: ComparisonResult
        switch sort.normalized(for: mode) {
        case .dateNewest:
            order = compare(lhs.watchedDate, rhs.watchedDate, ascending: false)
        case .dateOldest:
            order = compare(lhs.watchedDate, rhs.watchedDate, ascending: true)
        case .addedNewest:
            order = compare(lhs.addedAt, rhs.addedAt, ascending: false)
        case .addedOldest:
            order = compare(lhs.addedAt, rhs.addedAt, ascending: true)
        case .yearNewest:
            order = compare(releaseYear(lhs.year), releaseYear(rhs.year), ascending: false)
        case .yearOldest:
            order = compare(releaseYear(lhs.year), releaseYear(rhs.year), ascending: true)
        case .ratingHigh:
            order = compare(
                score(lhs, mode: ratingDisplayMode, includesTMDb: showTMDbRatingsInLists),
                score(rhs, mode: ratingDisplayMode, includesTMDb: showTMDbRatingsInLists),
                ascending: false
            )
        case .ratingLow:
            order = compare(
                score(lhs, mode: ratingDisplayMode, includesTMDb: showTMDbRatingsInLists),
                score(rhs, mode: ratingDisplayMode, includesTMDb: showTMDbRatingsInLists),
                ascending: true
            )
        case .titleAZ:
            order = lhs.title.localizedCaseInsensitiveCompare(rhs.title)
        case .titleZA:
            order = rhs.title.localizedCaseInsensitiveCompare(lhs.title)
        }
        if order != .orderedSame { return order == .orderedAscending }

        let titleOrder = lhs.title.localizedCaseInsensitiveCompare(rhs.title)
        if titleOrder != .orderedSame { return titleOrder == .orderedAscending }
        return lhs.id.uuidString < rhs.id.uuidString
    }

    private static func releaseYear(_ value: String) -> Int? {
        guard let year = Int(value.trimmingCharacters(in: .whitespacesAndNewlines)),
              year > 0 else { return nil }
        return year
    }

    private static func score(
        _ movie: Movie, mode: RatingDisplayMode, includesTMDb: Bool
    ) -> Double? {
        let value = includesTMDb ? movie.displayAverage(for: mode) : movie.groupAverage(for: mode)
        return value?.isFinite == true ? value : nil
    }

    private static func compare<Value: Comparable>(
        _ lhs: Value?, _ rhs: Value?, ascending: Bool
    ) -> ComparisonResult {
        switch (lhs, rhs) {
        case (nil, nil): return .orderedSame
        case (nil, _): return .orderedDescending
        case (_, nil): return .orderedAscending
        case let (lhs?, rhs?):
            if lhs == rhs { return .orderedSame }
            return (ascending ? lhs < rhs : lhs > rhs) ? .orderedAscending : .orderedDescending
        }
    }
}
