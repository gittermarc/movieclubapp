import XCTest

/// Drives the production snapshot/filter pipeline inside the offline fixture.
class RatingPersonalFilterUITestCase: RatingFlowUITestCase {
    @MainActor
    func launchPersonalList(extraArguments: [String] = []) -> XCUIApplication {
        launchFixture(extraArguments: ["-rating-ui-personal-list"] + extraArguments)
    }

    @MainActor
    func enableMissingFilter(in app: XCUIApplication) {
        let toggle = app.switches["content.filter.missingOwnRating"]
        XCTAssertTrue(toggle.waitForExistence(timeout: 5))
        if toggle.value as? String != "1" { toggle.tap() }
        assertLabel("Meine Bewertung fehlt", identifier: "rating.fixture.personalFilter", in: app)
    }

    @MainActor
    func assertVisibleCount(_ count: Int, in app: XCUIApplication, sheet: Bool = false,
                            file: StaticString = #filePath, line: UInt = #line) {
        assertLabel("Sichtbare Filme: \(count)",
                    identifier: sheet ? "rating.fixture.sheetVisibleCount" : "rating.fixture.visibleCount",
                    in: app, file: file, line: line)
    }

    @MainActor
    func assertLabel(_ label: String, identifier: String, in app: XCUIApplication,
                     file: StaticString = #filePath, line: UInt = #line) {
        let text = app.staticTexts[identifier]
        XCTAssertTrue(text.waitForExistence(timeout: 5), file: file, line: line)
        let expected = XCTNSPredicateExpectation(predicate: NSPredicate(format: "label == %@", label), object: text)
        XCTAssertEqual(XCTWaiter.wait(for: [expected], timeout: 5), .completed, file: file, line: line)
    }

    @MainActor
    func personalFixtureAction(_ action: String, in app: XCUIApplication) {
        let controls = app.buttons.matching(identifier: "rating.fixture.actions")
        guard let visible = controls.allElementsBoundByIndex.first(where: { $0.isHittable }) else {
            XCTFail("Keine sichtbare Fixture-Teststeuerung")
            return
        }
        visible.tap()
        let submenu = app.buttons["rating.fixture.personalActions"]
        XCTAssertTrue(submenu.waitForExistence(timeout: 3))
        submenu.tap()
        let button = app.buttons["rating.fixture.\(action)"]
        XCTAssertTrue(button.waitForExistence(timeout: 3))
        button.tap()
    }

    @MainActor
    func chooseFixtureMember(_ memberID: String, in app: XCUIApplication) {
        let member = app.buttons["rating.fixture.pickMember.\(memberID)"]
        XCTAssertTrue(member.waitForExistence(timeout: 3))
        member.tap()
        XCTAssertTrue(member.waitForNonExistence(timeout: 3))
    }

    @MainActor
    func assertPrimaryListStatus(_ expected: String, in app: XCUIApplication) {
        let standalone = app.staticTexts["content.ownRatingStatus.\(primaryMovieID)"]
        if standalone.exists {
            XCTAssertEqual(standalone.label, expected)
        } else {
            // NavigationLink may combine its label children into one button.
            let link = app.buttons.matching(NSPredicate(
                format: "label CONTAINS %@ AND label CONTAINS %@", "Entwurf fortsetzen", expected
            )).firstMatch
            XCTAssertTrue(link.waitForExistence(timeout: 5))
        }
    }
}
