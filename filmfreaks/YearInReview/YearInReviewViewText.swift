import Foundation

/// German presentation of the supplied facts. Formatting never determines a rank.
nonisolated enum YearInReviewViewText {
    private static let months = [
        "Januar", "Februar", "März", "April", "Mai", "Juni",
        "Juli", "August", "September", "Oktober", "November", "Dezember"
    ]

    static func month(_ number: Int) -> String {
        guard number > 0, number <= months.count else { return "Unbekannter Monat" }
        return months[number - 1]
    }

    // Configure the common formatter once. Never change its locale for another caller.
    private static let german = Locale(identifier: "de_DE")
    private static let germanNumbers = makeFormatter(locale: german)

    private static func makeFormatter(locale: Locale) -> NumberFormatter {
        let formatter = NumberFormatter()
        formatter.locale = locale
        formatter.numberStyle = .decimal
        formatter.minimumFractionDigits = 0
        formatter.maximumFractionDigits = 3
        formatter.roundingMode = .halfEven
        return formatter
    }

    static func number(_ value: Double, locale: Locale = Locale(identifier: "de_DE")) -> String {
        let formatter = locale == german ? germanNumbers : makeFormatter(locale: locale)
        return formatter.string(from: NSNumber(value: value))
            ?? value.formatted(.number.precision(.fractionLength(3)).locale(locale))
    }

    static func films(_ count: Int) -> String {
        count == 1 ? "1 Film" : "\(count) Filme"
    }

    static func contributions(_ count: Int) -> String {
        count == 1 ? "1 Beitrag" : "\(count) Beiträge"
    }

    static func basis(_ totals: YearInReviewTotals) -> String {
        let numbers = totals.numericCount == 1 ? "1 Zahl" : "\(totals.numericCount) Zahlen"
        let rows = totals.contributionCount == 1 ? "1 Beitrag" : "\(totals.contributionCount) Beiträgen"
        return "\(numbers) aus \(rows)"
    }

    static func cutoff(_ snapshot: YearInReviewSnapshot) -> String {
        let year = snapshot.report.year
        guard year == snapshot.currentYear else { return "Ganzes Jahr \(year)" }
        return "Bis \(snapshot.currentDay). \(month(snapshot.currentMonth)) \(year)"
    }

    static func emptyYear(_ snapshot: YearInReviewSnapshot) -> String {
        if snapshot.years.count == 1 && snapshot.report.undatedClubFilmCount > 0 {
            return "Bis zum Stichtag liegen nur Filme ohne Sichtungsdatum vor."
        }
        return "Für dieses Jahr sind noch keine Filme eingetragen."
    }

    static func reason(_ absence: YearInReviewAbsence) -> String {
        switch absence {
        case .noFilms:
            return "Für dieses Jahr sind noch keine Filme eingetragen."
        case .noMembers:
            return "Der Gruppe ist gerade kein Mitglied eindeutig zugeordnet."
        case .noContributions:
            return "Für dieses Jahr gibt es noch keine zugeordneten Beiträge."
        case .noNumbers:
            return "Es gibt nur Textbeiträge ohne Zahlenwertung."
        case .insufficientRatingVotes:
            return "Bisher hat kein Film zwei Stimmen, die gemeinsam in seine Wertung eingehen."
        case .insufficientIndividualScores:
            return "Für einen Vergleich braucht ein Film Noten von mindestens zwei Mitgliedern."
        case .noDisagreement:
            return "Bei jedem Film mit mehreren Noten wart ihr euch einig."
        case .noKnownGenres:
            return "Für diese Filme ist kein Genre bekannt."
        }
    }
}
