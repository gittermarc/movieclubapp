import Foundation

/// One wording for visible figures and their accessibility equivalents.
nonisolated struct YearInReviewStoryBilling {
    let page: YearInReviewStoryPage

    var films: String {
        let count = YearInReviewViewText.films(page.filmCount)
        return count + (page.perspective == .personal ? " mit deinem Beitrag" : " im Club")
    }

    var contributions: String {
        let count = page.highlightCount
        if page.perspective == .personal {
            return YearInReviewViewText.films(count) + " mit eigener Note"
        }
        let total = YearInReviewViewText.contributions(count)
        guard page.activeMemberCount > 0 else { return total }
        return total + (page.activeMemberCount == 1 ? " von einem Mitglied" : " von \(page.activeMemberCount) Mitgliedern")
    }

    var monthHeading: String {
        guard let month = page.reel.month, page.reel.leaders.contains(month) else { return "Filmmonat" }
        let count = page.reel.leaders.count
        return count == 1 ? "Stärkster Monat" : "Geteilte Spitze · \(count) Monate"
    }

    var monthFilms: String {
        guard page.filmCount > 1 else { return films }
        let count = "\(page.reel.monthFilmCount) von \(page.filmCount) Filmen"
        return count + (page.perspective == .personal ? " mit deinem Beitrag" : " im Club")
    }

    func calendarLabel(month: Int) -> String {
        let name = YearInReviewViewText.month(month)
        return "\(monthHeading). \(name) \(page.year). \(monthFilms). \(page.cutoff) · \(contributions)."
    }

    func openingLabel(titles: String) -> String {
        let title = page.perspective == .personal ? "Mein Filmjahr" : "Unser Filmjahr"
        return "\(title) \(page.year). \(films). \(contributions). \(page.cutoff). Filmauswahl · \(titles)."
    }
}
