import Foundation

/// Counts describe the applied snapshot. A pending profile/filter refresh has no count yet.
nonisolated struct ContentListCountPresentation: Equatable, Sendable {
    let text: String
    let accessibilityLabel: String

    static func make(
        totalCount: Int,
        resultCount: Int?,
        hasRestrictions: Bool,
        isCurrent: Bool
    ) -> Self {
        guard isCurrent else {
            return Self(text: "Wird aktualisiert …", accessibilityLabel: "Ergebnisse werden aktualisiert")
        }
        let total = max(0, totalCount)
        guard hasRestrictions else {
            return Self(text: total.formatted(), accessibilityLabel: total == 1 ? "1 Film" : "\(total.formatted()) Filme")
        }
        guard let resultCount else {
            return Self(text: "– von \(total.formatted())", accessibilityLabel: "Keine verfügbare Ergebnisanzahl, \(total.formatted()) Filme insgesamt")
        }
        let result = max(0, resultCount)
        return Self(
            text: "\(result.formatted()) von \(total.formatted())",
            accessibilityLabel: "\(result.formatted()) von \(total.formatted()) Filmen"
        )
    }
}
