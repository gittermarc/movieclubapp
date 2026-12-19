import Foundation

/// Presentation only. All thresholds, ties and distances are decided on the unrounded report.
nonisolated enum YearInReviewPersonalText {
    static func numeric(_ count: Int) -> String {
        count == 1 ? "1 Bewertung mit Note" : "\(count) Bewertungen mit Note"
    }

    static func averageTitle(_ numericCount: Int) -> String {
        numericCount == 1 ? "Deine Note · Einzelwert" : "Dein Jahresmittel"
    }

    static func score(_ value: Double) -> String {
        YearInReviewViewText.number(value) + " von 10"
    }

    static func title(_ filmID: UUID, in titles: [UUID: String]) -> String {
        let title = titles[filmID]?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return title.isEmpty ? "Film ohne Titel" : title
    }

    static func gap(_ gap: YearInReviewPersonalGap) -> String {
        let direction = gap.difference > 0 ? "höher" : "niedriger"
        return points(abs(gap.difference)) + " " + direction
    }

    static func basis(_ gap: YearInReviewPersonalGap) -> String {
        let mine = YearInReviewViewText.number(gap.value)
        let other = YearInReviewViewText.number(gap.otherAverage)
        if gap.otherCount == 1 {
            return "Du hast mit \(mine) bewertet. Es gibt eine andere Bewertung mit \(other)."
        }
        return "Du hast mit \(mine) bewertet. Der Schnitt aus \(gap.otherCount) anderen Bewertungen liegt bei \(other)."
    }

    static func peer(_ peer: YearInReviewPersonalPeer) -> String {
        "\(peer.sharedFilmCount) gemeinsame Filme · \(points(peer.averageDifference)) Abstand"
    }

    static var peerRule: String {
        let minimum = YearInReviewPersonalRules.minimumSharedFilms
        let limit = YearInReviewViewText.number(YearInReviewPersonalRules.maximumAverageDifference)
        return "Wir vergleichen Filme, die ihr beide benotet habt. Ab \(minimum) solchen Filmen zählt ein mittlerer Abstand von höchstens \(limit) Punkten als ähnlich."
    }

    static func noPeer(_ report: YearInReviewPersonalReport) -> String {
        if report.eligiblePeerCount == 0 {
            let minimum = YearInReviewPersonalRules.minimumSharedFilms
            return "Noch hat kein anderes Mitglied mindestens \(minimum) Filme benotet, für die du ebenfalls eine Note vergeben hast."
        }
        let limit = YearInReviewViewText.number(YearInReviewPersonalRules.maximumAverageDifference)
        return "Bei allen vergleichbaren Mitgliedern liegt der mittlere Abstand über \(limit) Punkten."
    }

    private static func points(_ value: Double) -> String {
        let displayed = YearInReviewViewText.number(value)
        if value > YearInReviewClubRules.tolerance && displayed == "0" {
            return "Weniger als 0,001 Punkte"
        }
        return displayed == "1" ? "1 Punkt" : displayed + " Punkte"
    }
}
