import Foundation

/// One formatting path. Captions and values stay separate, even when a title
/// itself contains a middle dot. The ticket uses spatial separation for that dot.
nonisolated enum YearInReviewCardText {
    private typealias Format = YearInReviewViewText

    nonisolated struct Field: Sendable, CustomDebugStringConvertible {
        let caption: String
        let value: String
        var line: String { "\(caption) · \(value)" }
        var debugDescription: String { "YearInReviewCardText.Field" }
    }

    static let brand = "The Movie Club"

    static func heading(for content: YearInReviewCardContent) -> String {
        let name = content.perspective == .personal ? "Mein Jahr" : "Unser Jahr"
        return "\(name) \(content.year)"
    }

    static func cutoff(for content: YearInReviewCardContent) -> String? {
        guard let date = content.cutoff else { return nil }
        return "Stand \(date.day). \(Format.month(date.month)) \(content.year)"
    }

    static func count(for content: YearInReviewCardContent) -> Field {
        let films = content.perspective == .personal ? "Filme mit meinem Beitrag" : "Filme im Club"
        return Field(caption: films, value: String(content.filmCount))
    }

    static func lines(for content: YearInReviewCardContent) -> [String] {
        var lines = [brand, heading(for: content)]
        if let date = cutoff(for: content) { lines.append(date) }
        lines.append(count(for: content).line)
        for highlight in content.highlights {
            lines.append(field(highlight, personal: content.perspective == .personal).line)
        }
        return lines
    }

    static func plainText(for content: YearInReviewCardContent) -> String {
        lines(for: content).joined(separator: "\n")
    }

    static func field(_ value: YearInReviewCardHighlight, personal: Bool) -> Field {
        switch value {
        case .month(let number, let count):
            return Field(caption: "Stärkster Monat", value: "\(Format.month(number)) mit \(filmBasis(count))")
        case .genre(let name, let count):
            return Field(caption: "Häufigstes Genre", value: "\(name) bei \(filmBasis(count))")
        case .average(let score, let numbers, let films):
            let heading = personal ? "Mein Durchschnitt" : "Durchschnitt"
            let basis = personal ? "eigenen Noten" : "Noten"
            let detail = "\(Format.number(score)) von 10 aus \(numbers) \(basis) zu \(filmBasis(films))"
            return Field(caption: heading, value: detail)
        case .title(let title):
            return Field(caption: "Spitzenfilm", value: title)
        }
    }

    private static func filmBasis(_ count: Int) -> String {
        count == 1 ? "1 Film" : "\(count) Filmen"
    }
}
