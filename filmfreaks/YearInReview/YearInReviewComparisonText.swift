import Foundation

/// Format local calendar components from the report. Never reinterpret a date
/// with the current device time zone or subtract a fixed interval from midnight.
nonisolated enum YearInReviewComparisonText {
    private typealias Format = YearInReviewViewText
    private static let minimum = YearInReviewComparisonRules.minimumFilms

    static func period(_ sample: YearInReviewComparisonSample) -> String {
        let dates = boundaries(month: sample.lastMonth, day: sample.lastDay)
        return "\(dates) \(sample.year)"
    }

    /// The year itself remains the value of the menu.
    static func yearMenu(_ snapshot: YearInReviewSnapshot, perspective: YearInReviewPerspective) -> String {
        let name = perspective == .personal ? "Mein Jahr" : "Unser Jahr"
        let current = snapshot.currentYear == snapshot.report.year
        let sample = snapshot.comparison?.selected
        let dates = boundaries(month: sample?.lastMonth ?? (current ? snapshot.currentMonth : 12),
                               day: sample?.lastDay ?? (current ? snapshot.currentDay : 31))
        return "Jahr wählen. \(name), \(dates)"
    }

    private static func boundaries(month: Int, day: Int) -> String {
        if month == 1 && day == 1 { return "1. Januar" }
        return "1. Januar bis \(day). \(Format.month(month))"
    }

    static func films(_ count: Int, personal: Bool) -> String {
        Format.films(count) + (personal ? " mit deinem Beitrag" : "")
    }

    static func basis(_ sample: YearInReviewComparisonSample) -> String {
        let votes = sample.numericCount == 1 ? "1 Note" : "\(sample.numericCount) Noten"
        let films = sample.numericFilmCount == 1 ? "1 Film" : "\(sample.numericFilmCount) Filmen"
        let prefix = sample.numericFilmCount < minimum ? "Einzelstand · " : ""
        return "\(prefix)\(votes) zu \(films)"
    }

    static func filmChange(_ report: YearInReviewComparison) -> String {
        guard let change = report.filmDifference else {
            return "Für \(report.previous.year) fehlt die Vergleichsbasis."
        }
        let subject = report.memberID == nil ? "" : " mit deinem Beitrag"
        guard change != 0 else { return "Gleich viele Filme" + subject }
        let direction = change > 0 ? "mehr" : "weniger"
        return "\(Format.films(abs(change))) \(direction)" + subject
    }

    static func averageChange(_ report: YearInReviewComparison) -> String {
        guard let change = report.averageDifference else {
            return "Für den Vergleich der Durchschnittsnoten brauchen beide Zeiträume mindestens \(minimum) Filme mit Note."
        }
        let personal = report.memberID != nil
        guard change != 0 else {
            return personal ? "Du hast im Schnitt gleich hoch bewertet." : "Der Schnitt ist gleich geblieben."
        }
        let amount = points(change, unit: "Punkt")
        let direction = change > 0 ? "höher" : "niedriger"
        return personal
            ? "Du hast im Schnitt \(amount) \(direction) bewertet."
            : "Der Schnitt liegt um \(amount) \(direction)."
    }

    static func genreChange(_ shift: YearInReviewGenreShift, name: String) -> String {
        let direction = shift.percentagePoints > 0 ? "mehr" : "weniger"
        let amount = points(shift.percentagePoints, unit: "Prozentpunkt")
        return "\(name) · \(amount) \(direction)"
    }

    static func genreBasis(_ shift: YearInReviewGenreShift, in report: YearInReviewComparison) -> String {
        let selected = report.selected
        let previous = report.previous
        return "\(selected.year) · \(shift.selectedCount) von \(selected.coveredFilmCount) Filmen"
            + " / \(previous.year) · \(shift.previousCount) von \(previous.coveredFilmCount) Filmen"
    }

    static func missingGenres(_ report: YearInReviewComparison) -> String {
        let current = "\(report.selected.year) · \(Format.films(report.selected.coveredFilmCount))"
        let earlier = "\(report.previous.year) · \(Format.films(report.previous.coveredFilmCount))"
        return "Für einen Vergleich brauchen beide Zeiträume mindestens \(minimum) Filme mit bekanntem Genre."
            + " \(current) / \(earlier)"
    }

    private static func points(_ change: Double, unit: String) -> String {
        let value = Format.number(abs(change))
        if change != 0 && value == "0" { return "weniger als 0,001 \(unit)e" }
        return value == "1" ? "1 \(unit)" : "\(value) \(unit)e"
    }
}
