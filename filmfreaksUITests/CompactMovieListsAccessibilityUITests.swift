import CoreGraphics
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
        revealRatingInList(rate, in: app)
        rate.tap()
        XCTAssertTrue(app.buttons["rating.editor.close"].waitForExistence(timeout: 5))
        closeFlow(in: app)
        let activity = app.buttons["content.context.activity"]
        reveal(activity, in: app)
        activity.tap()
        XCTAssertTrue(app.descendants(matching: .any).matching(identifier: "rating.fixture.activity").firstMatch.waitForExistence(timeout: 5))
    }

    /// At large text the middle of the window can be inside the fixed header.
    /// Keep the original eight forward and twelve return attempts as a ceiling.
    @MainActor
    private func revealRatingInList(_ button: XCUIElement, in app: XCUIApplication) {
        let window = app.windows.firstMatch
        let list = app.descendants(matching: .any).matching(identifier: "content.movies.scroll").firstMatch
        let field = app.textFields["Filme durchsuchen"]
        var gesture = ShellViewportGesture()
        for attempt in 0..<20 {
            if button.exists && button.isHittable { return }
            guard list.exists, field.exists else { break }
            let bounds = window.frame
            let visible = bounds.intersection(list.frame)
            let bottom = min(visible.maxY, field.frame.minY - 4)
            let area = CGRect(x: visible.minX, y: visible.minY,
                              width: visible.width, height: bottom - visible.minY)
            guard !visible.isEmpty, bottom - visible.minY > 44 else { break }
            let target = button.exists ? button.frame : nil
            let step = gesture.next(in: area, target: target, passedTarget: attempt >= 8)
            let origin = window.coordinate(withNormalizedOffset: .zero)
            let start = origin.withOffset(CGVector(dx: step.start.x - bounds.minX, dy: step.start.y - bounds.minY))
            let end = origin.withOffset(CGVector(dx: step.end.x - bounds.minX, dy: step.end.y - bounds.minY))
            print("TMC-FIX08 Kompaktliste Geste=\(attempt + 1) Fläche=\(area) Ziel=\(String(describing: target))")
            start.press(forDuration: 0.1, thenDragTo: end, withVelocity: step.fast ? .fast : .slow,
                        thenHoldForDuration: 0.15)
        }
        XCTAssertTrue(button.exists)
        XCTAssertTrue(button.isHittable)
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
