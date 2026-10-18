import XCTest
import UIKit

/// Run on an iPad simulator in landscape. The fixture resizes the real shell's
/// frame, so GeometryReader, native split collapse and the actual hosts execute.
final class AppShellAdaptiveNavigationUITests: AppShellUITestCase {
    private let movieID = "A29D3723-EF99-4F96-BD93-A221C603A400"

    @MainActor
    func testWideNarrowWideKeepsSelectedMovieCollectionQueryAndSingleDetail() throws {
        defer { XCUIDevice.shared.orientation = .portrait }
        let app = try launchWideShell()
        let storeIdentity = app.staticTexts["shell.fixture.storeIdentity"].label
        selectTab("Filme", rawValue: "movies", in: app)
        waitLabel("shell.movies.layout", equals: "twoColumns", in: app)
        let search = app.textFields["In Gesehen suchen"]
        XCTAssertTrue(search.waitForExistence(timeout: 5))
        search.tap()
        search.typeText("Lokaler")
        if app.buttons["Abbrechen"].exists { app.buttons["Abbrechen"].tap() }
        fixtureAction("movie", in: app)
        waitLabel("shell.fixture.selectedMovieID", equals: movieID, in: app)
        waitLabel("shell.fixture.detailInstanceCount", equals: "1", in: app)

        for _ in 0..<2 {
            fixtureAction("resize.compact", in: app)
            waitLabel("shell.movies.layout", equals: "compact", in: app)
            waitLabel("shell.fixture.selectedMovieID", equals: movieID, in: app)
            waitLabel("shell.fixture.moviePathCount", equals: "1", in: app)
            fixtureAction("resize.wide", in: app)
            waitLabel("shell.movies.layout", equals: "twoColumns", in: app)
            waitLabel("shell.fixture.detailInstanceCount", equals: "1", in: app)
        }
        XCTAssertEqual(search.value as? String, "Lokaler")
        XCTAssertEqual(app.staticTexts["shell.fixture.storeIdentity"].label, storeIdentity)
        waitLabel("shell.fixture.detailPeakCount", equals: "1", in: app)
    }

    @MainActor
    func testResizeWhileDetailDraftOpenKeepsOneEditorAndUnsubmittedInput() throws {
        defer { XCUIDevice.shared.orientation = .portrait }
        let app = try launchWideShell()
        fixtureAction("movie", in: app)
        let open = app.buttons["rating.editor.open"]
        reveal(open, in: app)
        open.tap()
        let comment = app.textViews["rating.editor.comment"]
        reveal(comment, in: app)
        comment.tap()
        comment.typeText("Ein Entwurf bleibt beim Fensterwechsel erhalten.")
        for width in ["compact", "wide", "compact"] {
            app.buttons["shell.fixture.rating.resize.\(width)"].tap()
            XCTAssertTrue(app.buttons["rating.editor.close"].exists)
            XCTAssertEqual(app.textViews.matching(identifier: "rating.editor.comment").count, 1)
            XCTAssertEqual(comment.value as? String, "Ein Entwurf bleibt beim Fensterwechsel erhalten.")
        }
        app.buttons["rating.editor.close"].tap()
        XCTAssertTrue(app.buttons["rating.editor.close"].waitForNonExistence(timeout: 8))
        waitLabel("shell.fixture.selectedMovieID", equals: movieID, in: app)
        waitLabel("shell.movies.layout", equals: "compact", in: app)
        waitLabel("shell.fixture.detailPeakCount", equals: "1", in: app)
        waitLabel("shell.fixture.submittedRatingCount", equals: "0", in: app)
        reveal(open, in: app)
        open.tap()
        reveal(comment, in: app)
        XCTAssertEqual(comment.value as? String, "Ein Entwurf bleibt beim Fensterwechsel erhalten.")
    }

    @MainActor
    func testRemovedSelectionShowsUnavailableAndGroupABAInvalidatesIt() throws {
        defer { XCUIDevice.shared.orientation = .portrait }
        let app = try launchWideShell()
        fixtureAction("movie", in: app)
        waitLabel("shell.fixture.detailInstanceCount", equals: "1", in: app)
        fixtureAction("remove-movie", in: app)
        XCTAssertTrue(app.descendants(matching: .any).matching(identifier: "shell.movies.unavailable")
            .firstMatch.waitForExistence(timeout: 8))
        waitLabel("shell.fixture.selectedMovieID", equals: movieID, in: app)
        waitLabel("shell.fixture.detailInstanceCount", equals: "0", in: app)
        fixtureAction("group", in: app)
        waitLabel("shell.fixture.selectedMovieID", equals: "none", in: app)
        fixtureAction("group", in: app)
        waitLabel("shell.fixture.groupID", equals: "shell-ui-group-a", in: app)
        waitLabel("shell.fixture.selectedMovieID", equals: "none", in: app)
        waitLabel("shell.fixture.selectedTab", equals: "movies", in: app)
        waitLabel("shell.fixture.detailPeakCount", equals: "1", in: app)
    }

    @MainActor
    func testAccessibilityTextChoosesCompactOnAnActuallyWideWindow() throws {
        defer { XCUIDevice.shared.orientation = .portrait }
        let app = try launchWideShell(arguments: ["-UIPreferredContentSizeCategoryName",
                                                "UICTContentSizeCategoryAccessibilityXXXL"])
        fixtureAction("movie", in: app)
        waitLabel("shell.movies.layout", equals: "compact", in: app)
        waitLabel("shell.fixture.selectedMovieID", equals: movieID, in: app)
        waitLabel("shell.fixture.detailPeakCount", equals: "1", in: app)
    }

    @MainActor
    func testRemovingSelectedMovieKeepsTheOpenRatingHostAndItsDraftUntilClose() throws {
        defer { XCUIDevice.shared.orientation = .portrait }
        let app = try launchWideShell()
        fixtureAction("movie", in: app)
        let open = app.buttons["rating.editor.open"]
        reveal(open, in: app)
        open.tap()
        let comment = app.textViews["rating.editor.comment"]
        reveal(comment, in: app)
        comment.tap()
        comment.typeText("Der entfernte Film darf den offenen Entwurf nicht schließen.")
        app.buttons["shell.fixture.rating.removeMovie"].tap()
        XCTAssertTrue(app.staticTexts["Film nicht mehr verfügbar"].firstMatch.waitForExistence(timeout: 8))
        XCTAssertTrue(app.buttons["rating.editor.close"].exists)
        XCTAssertEqual(app.buttons.matching(identifier: "rating.editor.close").count, 1)
        XCTAssertFalse(app.buttons["rating.editor.save"].exists)
        app.buttons["rating.editor.close"].tap()
        XCTAssertTrue(app.buttons["rating.editor.close"].waitForNonExistence(timeout: 8))
        XCTAssertTrue(app.descendants(matching: .any).matching(identifier: "shell.movies.unavailable")
            .firstMatch.waitForExistence(timeout: 8))
        waitLabel("shell.fixture.detailInstanceCount", equals: "0", in: app)
        fixtureAction("restore-movie", in: app)
        reveal(open, in: app)
        open.tap()
        reveal(comment, in: app)
        XCTAssertEqual(comment.value as? String, "Der entfernte Film darf den offenen Entwurf nicht schließen.")
        waitLabel("shell.fixture.submittedRatingCount", equals: "0", in: app)
    }

    @MainActor
    func testRealIPadOrientationRoundTripKeepsMovieTabAndOneUnsubmittedEditor() throws {
        defer { XCUIDevice.shared.orientation = .portrait }
        let app = try launchWideShell()
        fixtureAction("movie", in: app)
        let identity = app.staticTexts["shell.fixture.storeIdentity"].label
        for orientation in [UIDeviceOrientation.portrait, .landscapeRight] {
            XCUIDevice.shared.orientation = orientation
            waitLabel("shell.fixture.selectedMovieID", equals: movieID, in: app)
            waitLabel("shell.fixture.selectedTab", equals: "movies", in: app)
            waitLabel("shell.fixture.detailInstanceCount", equals: "1", in: app)
            waitLabel("shell.fixture.detailPeakCount", equals: "1", in: app)
            let frame = app.windows.firstMatch.frame
            if orientation == .portrait { XCTAssertGreaterThan(frame.height, frame.width) }
            else { XCTAssertGreaterThan(frame.width, frame.height) }
        }
        let open = app.buttons["rating.editor.open"]
        reveal(open, in: app)
        open.tap()
        let comment = app.textViews["rating.editor.comment"]
        reveal(comment, in: app)
        comment.tap()
        comment.typeText("Mein Entwurf übersteht auch die echte iPad-Drehung.")
        for orientation in [UIDeviceOrientation.portrait, .landscapeRight] {
            XCUIDevice.shared.orientation = orientation
            XCTAssertTrue(app.buttons["rating.editor.close"].waitForExistence(timeout: 5))
            XCTAssertEqual(app.textViews.matching(identifier: "rating.editor.comment").count, 1)
            XCTAssertEqual(comment.value as? String, "Mein Entwurf übersteht auch die echte iPad-Drehung.")
        }
        app.buttons["rating.editor.close"].tap()
        XCTAssertTrue(app.buttons["rating.editor.close"].waitForNonExistence(timeout: 8))
        waitLabel("shell.fixture.selectedMovieID", equals: movieID, in: app)
        waitLabel("shell.fixture.selectedTab", equals: "movies", in: app)
        waitLabel("shell.fixture.detailPeakCount", equals: "1", in: app)
        waitLabel("shell.fixture.submittedRatingCount", equals: "0", in: app)
        XCTAssertEqual(app.staticTexts["shell.fixture.storeIdentity"].label, identity)
    }

    @MainActor
    private func launchWideShell(arguments: [String] = []) throws -> XCUIApplication {
        XCUIDevice.shared.orientation = .landscapeLeft
        let app = launchShell(arguments: arguments)
        try XCTSkipIf(app.windows.firstMatch.frame.width < 900,
                      "Dieser Test benötigt ein iPad-Fenster ab 900 Punkten in Querformat.")
        return app
    }
}
