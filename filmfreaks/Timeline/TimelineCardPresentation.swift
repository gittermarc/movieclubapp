import Foundation

/// One read-only projection for both the visible information and its spoken summary.
nonisolated struct TimelineCardPresentation: Equatable {
    let title: String
    let year: String
    let watchedDateText: String
    let locationText: String?
    let ratingText: String?

    init(
        movie: Movie,
        showRatings: Bool,
        showTMDbRatingsInLists: Bool,
        ratingDisplayMode: RatingDisplayMode,
        locale: Locale,
        calendar: Calendar,
        timeZone: TimeZone
    ) {
        title = movie.title
        year = movie.year
        if let date = movie.watchedDate {
            let formatter = DateFormatter()
            formatter.locale = locale
            formatter.calendar = calendar
            formatter.timeZone = timeZone
            formatter.dateStyle = .medium
            formatter.timeStyle = .none
            watchedDateText = formatter.string(from: date)
        } else {
            watchedDateText = "Datum unbekannt"
        }
        locationText = movie.watchedLocation.flatMap {
            $0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : $0
        }
        let average = showTMDbRatingsInLists
            ? movie.displayAverage(for: ratingDisplayMode)
            : movie.groupAverage(for: ratingDisplayMode)
        if showRatings, let average {
            ratingText = String(format: "%.1f", locale: locale, average)
        } else {
            ratingText = nil
        }
    }

    var accessibilityLabel: String {
        var parts = [title, year, watchedDateText]
        if let locationText { parts.append(locationText) }
        if let ratingText { parts.append("Bewertung: \(ratingText) von 10") }
        return parts.filter { !$0.isEmpty }.joined(separator: ", ")
    }
}
