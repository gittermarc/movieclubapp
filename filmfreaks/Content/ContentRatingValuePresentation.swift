import Foundation

/// The number and its actual source travel together. Contribution ownership is
/// projected separately and does not depend on the existence of a number.
nonisolated struct ContentRatingValuePresentation: Equatable, Sendable {
    nonisolated enum Source: Equatable, Sendable {
        case groupCriteria
        case groupFazit
        case groupCriteriaFallback
        case tmdb

        var title: String {
            switch self {
            case .groupCriteria: return "Gruppe · Kriterien"
            case .groupFazit: return "Gruppe · Fazit"
            case .groupCriteriaFallback: return "Gruppe · Kriterien-Fallback"
            case .tmdb: return "TMDb"
            }
        }

        var accessibilityTitle: String {
            switch self {
            case .groupCriteria: return "Gruppendurchschnitt aus den Kriterien"
            case .groupFazit: return "Gruppendurchschnitt aus dem Fazit"
            case .groupCriteriaFallback: return "Gruppendurchschnitt aus den Kriterien, da kein Fazit vergeben ist"
            case .tmdb: return "TMDb-Bewertung"
            }
        }
    }

    let value: Double
    let source: Source

    var accessibilityLabel: String {
        "\(source.accessibilityTitle), \(String(format: "%.1f", value)) von 10"
    }

    static func make(
        movie: Movie,
        ratingDisplayMode: RatingDisplayMode,
        showRatings: Bool,
        showTMDbRatingsInLists: Bool
    ) -> Self? {
        guard showRatings else { return nil }

        switch ratingDisplayMode {
        case .ratingAverage:
            if let value = movie.averageRating {
                return Self(value: value, source: .groupCriteria)
            }
        case .fazitAverage:
            if let value = movie.averageFazit {
                return Self(value: value, source: .groupFazit)
            }
            if let value = movie.averageRating {
                return Self(value: value, source: .groupCriteriaFallback)
            }
        }

        if showTMDbRatingsInLists, let value = movie.tmdbRating {
            return Self(value: value, source: .tmdb)
        }
        return nil
    }
}
