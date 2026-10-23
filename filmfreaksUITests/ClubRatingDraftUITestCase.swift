import XCTest

class ClubRatingDraftUITestCase: ClubHomeUITestCase {
    let ratedID = "53678330-A695-4141-A8AA-AB52404F08CA"
    let extraID = "88888888-8888-4888-8888-000000000005"
    let fourthID = "88888888-8888-4888-8888-000000000006"
    let corruptID = "88888888-8888-4888-8888-000000000002"
    let rawNew = "  Meine angefangene Rezension.\n\nMit unverändertem zweitem Absatz.  "
    let rawChange = "  Meine noch nicht abgegebene Änderung.  "

    @MainActor
    func launchDrafts(scenario: String = "full", arguments: [String] = []) -> XCUIApplication {
        let app = launchClub(scenario: scenario, arguments: ["-club-rating-drafts"] + arguments)
        XCTAssertFalse(app.staticTexts["shell.fixture.drafts.error"].exists)
        return app
    }

    @MainActor
    func resume(_ id: String, in app: XCUIApplication) {
        let button = app.buttons["shell.club.draft.resume.\(id)"]
        for _ in 0..<8 {
            if button.exists && button.isHittable { break }
            app.swipeDown()
        }
        reveal(button, in: app)
        XCTAssertGreaterThanOrEqual(button.frame.height, 44)
        button.tap()
        XCTAssertTrue(app.buttons["rating.editor.close"].waitForExistence(timeout: 5))
    }

    @MainActor
    func assertRaw(_ value: String, in app: XCUIApplication) {
        let comment = app.textViews["rating.editor.comment"]
        reveal(comment, in: app)
        let expected = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value == %@", value), object: comment)
        XCTAssertEqual(XCTWaiter.wait(for: [expected], timeout: 5), .completed)
        XCTAssertEqual(app.textViews.matching(identifier: "rating.editor.comment").count, 1)
    }

    @MainActor
    func closeEditor(in app: XCUIApplication) {
        let close = app.buttons["rating.editor.close"]
        close.tap()
        XCTAssertTrue(close.waitForNonExistence(timeout: 5))
    }

    @MainActor
    func draftEditorAction(_ action: String, in app: XCUIApplication) {
        let buttons = app.buttons.matching(identifier: "shell.fixture.drafts.\(action)")
        guard let button = buttons.allElementsBoundByIndex.first(where: { $0.isHittable }) else {
            XCTFail("Die Entwurfsaktion muss im sichtbaren Editor erreichbar sein")
            return
        }
        button.tap()
    }

    @MainActor
    func checkMissingCount(_ expected: Int, in app: XCUIApplication) {
        let count = app.staticTexts["shell.club.missing-ratings-count"]
        reveal(count, in: app)
        waitLabel("shell.club.missing-ratings-count", equals: "\(expected) fehlende Bewertungen", in: app)
    }
}
