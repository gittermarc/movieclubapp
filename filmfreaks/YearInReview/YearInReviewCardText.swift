import Foundation

/// Text, reading order and punctuation are shared by all card consumers.
/// No lookup of local labels, settings, dates, profiles or film metadata.
nonisolated enum YearInReviewCardText {
    private typealias Format = YearInReviewViewText

    static func heading(for content: YearInReviewCardContent) -> String {
        let name = content.perspective == .personal ? "Mein Jahr" : "Unser Jahr"
        return "\(name) \(content.year)"
    }

    static func lines(for content: YearInReviewCardContent) -> [String] {
        let personal = content.perspective == .personal
        let films = personal ? "Filme mit meinem Beitrag" : "Filme im Club"
        var lines = ["The Movie Club", heading(for: content)]
        if let date = content.cutoff {
            lines.append("Stand \(date.day). \(Format.month(date.month)) \(content.year)")
        }
        lines.append("\(films) · \(content.filmCount)")
        for highlight in content.highlights {
            lines.append(line(highlight, personal: personal))
        }
        return lines
    }

    static func plainText(for content: YearInReviewCardContent) -> String {
        lines(for: content).joined(separator: "\n")
    }

    private static func line(_ value: YearInReviewCardHighlight, personal: Bool) -> String {
        switch value {
        case .month(let number, let count):
            return "Stärkster Monat · \(Format.month(number)) mit \(filmBasis(count))"
        case .genre(let name, let count):
            return "Häufigstes Genre · \(name) bei \(filmBasis(count))"
        case .average(let score, let numbers, let films):
            let heading = personal ? "Mein Durchschnitt" : "Durchschnitt"
            let basis = personal ? "eigenen Noten" : "Noten"
            return "\(heading) · \(Format.number(score)) von 10 aus \(numbers) \(basis) zu \(filmBasis(films))"
        case .title(let title):
            return "Spitzenfilm · \(title)"
        }
    }

    private static func filmBasis(_ count: Int) -> String {
        count == 1 ? "1 Film" : "\(count) Filmen"
    }
}
