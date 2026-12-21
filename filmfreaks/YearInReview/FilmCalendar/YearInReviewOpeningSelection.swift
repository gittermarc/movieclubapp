/// Assign at most five places, one per non-exhausted month each round.
/// A partial round samples across the remaining months. Within each
/// month the same rule samples across its ordered films.
nonisolated enum YearInReviewOpeningSelection {
    private static let limit = 5

    static func posters(months: [Int], byMonth: [Int: [YearInReviewPosterFilm]]) -> [YearInReviewPosterFilm] {
        var remaining = limit
        var places: [Int: Int] = [:]
        while remaining > 0 {
            let available = months.filter { month in
                places[month, default: 0] < byMonth[month, default: []].count
            }
            guard !available.isEmpty else { break }
            for position in offsets(count: available.count, places: remaining) {
                places[available[position], default: 0] += 1
                remaining -= 1
            }
        }
        var result: [YearInReviewPosterFilm] = []
        for month in months {
            guard let count = places[month], let films = byMonth[month] else { continue }
            for position in offsets(count: films.count, places: count) {
                result.append(films[position])
            }
        }
        return result
    }

    /// Endpoints and equally spaced interior positions, rounded to the
    /// nearest index (half up). A single slot uses the earlier midpoint.
    private static func offsets(count: Int, places: Int) -> [Int] {
        let take = min(count, places)
        guard take > 0 else { return [] }
        if take == 1 { return [(count - 1) / 2] }
        let intervals = take - 1
        return (0..<take).map { ($0 * (count - 1) + intervals / 2) / intervals }
    }
}
