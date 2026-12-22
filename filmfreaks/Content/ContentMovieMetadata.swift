import Foundation

/// Formats existing values only. A missing date contributes no date or separator.
struct ContentMovieMetadata {
    let line: String?
    let suggestion: String?

    @MainActor
    static func linkLabel(movie: Movie, status: ContentOwnRatingStatus,
                          display: DisplaySettings, style: MovieViewStyle) -> String {
        let facts = Self(movie: movie, display: display, style: style)
        let value = ContentRatingValuePresentation.forLibrary(movie, display: display)
        let fields: [String?] = [
            movie.title, facts.line, facts.suggestion,
            ContentOwnRatingStatusView.title(for: status), value?.accessibilityLabel
        ]
        return fields.compactMap { $0 }.joined(separator: ", ")
    }

    init(movie: Movie, display: DisplaySettings, style: MovieViewStyle) {
        let detailed = style == .cards || display.surfaceStyle != .standard
        var parts: [String] = []
        if (detailed || style == .posterGrid), display.showMovieYearInLists, !movie.year.isEmpty {
            parts.append(movie.year)
        }
        if detailed, display.showWatchedDate, let date = movie.watchedDateText {
            parts.append(date)
        }
        if detailed, display.showWatchedLocation, let location = movie.watchedLocation, !location.isEmpty {
            parts.append(location)
        }
        line = parts.isEmpty ? nil : parts.joined(separator: " • ")
        if detailed, display.showSuggestedBy, let name = movie.suggestedBy, !name.isEmpty {
            suggestion = "Vorgeschlagen von: \(name)"
        } else {
            suggestion = nil
        }
    }
}
