import XCTest

final class CompactMovieListsAccessibilityUITests: CompactMovieListsUITestCase {
    @MainActor
    func testLocalMemberSelectionResolvesUnavailablePersonalResultCount() {
        let app = launchCompactLists(extraArguments: ["-rating-ui-no-profile"])
        chooseListAction("content.filter.missingOwnRating", in: app)
        assertResultCount("Keine verfügbare Ergebnisanzahl, 2 Filme insgesamt", in: app)
        XCTAssertTrue(app.buttons["content.empty.selectMember"].waitForExistence(timeout: 5))
        let member = app.buttons["content.context.member"]
        XCTAssertTrue(member.isHittable)
        member.tap()
        chooseFixtureMember(firstMemberID, in: app)
        assertResultCount("2 von 2 Filmen", in: app)
        XCTAssertTrue(app.buttons["content.filter.clear.personal"].exists)
    }

    @MainActor
    func testLocalContextLongNamesAndMenusStayOperableAtLargeTextOnNarrowScreen() {
        let app = launchCompactLists(extraArguments: [
            "-rating-ui-large-text", "-rating-ui-long-context", "-rating-ui-narrow-screen"
        ])
        let group = app.buttons["content.context.group"]
        XCTAssertTrue(group.waitForExistence(timeout: 5))
        XCTAssertTrue(group.isHittable)
        XCTAssertTrue(group.label.contains("Lokale Sammlung"))
        group.tap()
        app.buttons["rating.fixture.pickGroup.other"].tap()
        XCTAssertTrue(group.waitForExistence(timeout: 5))
        XCTAssertTrue(group.label.contains("besonders langen Gruppennamen"))
        let member = app.buttons["content.context.member"]
        XCTAssertTrue(member.isHittable)
        XCTAssertTrue(member.label.contains("besonders langen Anzeigenamen"))
        member.tap()
        chooseFixtureMember(secondMemberID, in: app)
        XCTAssertTrue(member.isHittable)
        chooseListAction("content.filter.missingOwnRating", in: app)
        assertResultCount("2 von 2 Filmen", in: app)
        chooseView("compactList", in: app)
        let rate = app.buttons["rating.movie.open.\(primaryMovieID)"]
        reveal(rate, in: app)
        rate.tap()
        XCTAssertTrue(app.buttons["rating.editor.close"].waitForExistence(timeout: 5))
        closeFlow(in: app)
        let activity = app.buttons["content.context.activity"]
        reveal(activity, in: app)
        activity.tap()
        XCTAssertTrue(app.descendants(matching: .any).matching(identifier: "rating.fixture.activity").firstMatch.waitForExistence(timeout: 5))
    }

    @MainActor
    func testPosterDeletionUsesConfirmationAfterFilteringAndSort() {
        let app = launchCompactLists()
        chooseListAction("content.sort.titleZA", in: app)
        search("Zweiter", in: app)
        assertResultCount("1 von 2 Filmen", in: app)
        chooseView("posterGrid", in: app)
        let poster = app.buttons["rating.movie.grid.\(secondMovieID)"]
        reveal(poster, in: app)
        XCTAssertTrue(poster.label.contains("Zweiter Film"))
        poster.press(forDuration: 1)
        let delete = app.buttons["Löschen"]
        XCTAssertTrue(delete.waitForExistence(timeout: 3))
        delete.tap()
        let alert = app.alerts["Film löschen?"]
        XCTAssertTrue(alert.waitForExistence(timeout: 3))
        XCTAssertTrue(alert.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "Zweiter Film")).firstMatch.exists)
        alert.buttons["Löschen"].tap()
        assertResultCount("0 von 1 Filmen", in: app)
        app.buttons["content.filter.clear.search"].tap()
        assertResultCount("1 Film", in: app)
        XCTAssertTrue(app.buttons["rating.movie.grid.\(primaryMovieID)"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["rating.movie.grid.\(secondMovieID)"].exists)
    }
}
