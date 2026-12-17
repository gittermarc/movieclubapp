import XCTest

extension AppShellUITestCase {
    /// Only boolean markers enter the exported log. The screenshot and
    /// element tree stay in the local result bundle.
    @MainActor
    func searchDetailFailure(in app: XCUIApplication) -> String {
        guard app.state == .runningForeground else { return "Suchdetail · App nicht im Vordergrund" }
        let all = app.descendants(matching: .any)
        let sheet = app.sheets.firstMatch.exists
        let title = all.matching(identifier: "movie.metadata.hero.title").firstMatch.exists
        let scroll = all.matching(identifier: "search.detail.scroll").firstMatch.exists
        let close = all.matching(identifier: "search.detail.recommendations.close").firstMatch.exists
        let invalid = app.staticTexts["Gruppe oder Profil gewechselt"].firstMatch.exists
        let matches = all.matching(identifier: "search.detail.recommendations").firstMatch.exists
        let unavailable = all.matching(identifier: "search.detail.recommendations.unavailable").firstMatch.exists
        let result = "PR05-FIX01 Suchdetail · Sheet=\(sheet) Titel=\(title) Scroll-ID=\(scroll) "
            + "Schließen=\(close) Kontextwechsel=\(invalid) Treffer=\(matches) Leer=\(unavailable)"
        print(result)
        viewportEvidence("PR05-FIX01-Suchdetail", in: app)
        return result
    }
}
