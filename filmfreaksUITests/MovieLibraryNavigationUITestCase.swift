import XCTest
import CoreGraphics

/// Uses the real movie split and refresh coordinator with isolated, manually gated reads.
class MovieLibraryNavigationUITestCase: AppShellRefreshUITestCase {
    let watchedID = "A29D3723-EF99-4F96-BD93-A221C603A400"
    let backlogID = "5AD68207-8C90-4690-BD61-14A741EC5DCB"

    @MainActor
    func launchMovieLibrary() -> XCUIApplication {
        let app = launchRefresh(arguments: ["-shell-ui-start-narrow", "-shell-ui-movie-column-feedback"])
        waitLabel("shell.fixture.refresh.completedCount", equals: "1", in: app)
        selectTab("Filme", rawValue: "movies", in: app)
        waitLabel("shell.movies.layout", equals: "compact", in: app)
        assertCollection(in: app)
        return app
    }

    @MainActor
    func assertCollection(in app: XCUIApplication,
                          file: StaticString = #filePath, line: UInt = #line) {
        waitLabel("shell.fixture.moviePresentation", equals: "collection", in: app, file: file, line: line)
        let mode = app.segmentedControls["content.list.mode"]
        XCTAssertTrue(mode.waitForExistence(timeout: 5), file: file, line: line)
        let visible = XCTNSPredicateExpectation(predicate: NSPredicate(format: "hittable == true"), object: mode)
        XCTAssertEqual(XCTWaiter.wait(for: [visible], timeout: 5), .completed, file: file, line: line)
        XCTAssertEqual(app.buttons.matching(identifier: "content.context.group").count, 1, file: file, line: line)
        XCTAssertTrue(app.buttons["content.context.group"].isHittable, file: file, line: line)
        let back = app.buttons["shell.movies.back"]
        XCTAssertFalse(back.exists && back.isHittable, file: file, line: line)
    }

    private func movieButtonID(_ movieID: String, style: String) -> String {
        style == "posterGrid" ? "rating.movie.grid.\(movieID)" : "content.movie.open.\(movieID)"
    }

    @MainActor
    func openMovie(_ movieID: String, style: String, in app: XCUIApplication) {
        let identifier = movieButtonID(movieID, style: style)
        let open = app.buttons[identifier]
        reveal(open, in: app)
        open.tap()
        waitLabel("shell.fixture.selectedMovieID", equals: movieID, in: app)
        waitLabel("shell.fixture.moviePresentation", equals: "detail", in: app)
        // Inspect the actual split after the transition, including on timeout.
        XCTAssertTrue(app.buttons["shell.movies.back"].waitForExistence(timeout: 5), backDiagnostic(in: app))
        XCTAssertEqual(app.buttons.matching(identifier: "shell.movies.back").count, 1)
        XCTAssertTrue(app.buttons["shell.movies.back"].isHittable)
        let mode = app.segmentedControls["content.list.mode"]
        XCTAssertFalse(mode.exists && mode.isHittable, backDiagnostic(in: app))
        waitLabel("shell.fixture.detailInstanceCount", equals: "1", in: app)
    }

    @MainActor
    func pullMovies(_ movieID: String, style: String, in app: XCUIApplication) {
        let lists = app.descendants(matching: .any).matching(identifier: "content.movies.scroll")
        XCTAssertTrue(lists.firstMatch.waitForExistence(timeout: 5))
        // The identifier can belong to a SwiftUI group with no hit point.
        // As in the measured scroll route, require the actual film inside
        // its scrolling ancestor and begin the drag on the visible row.
        let identifier = movieButtonID(movieID, style: style)
        let row = app.buttons.matching(identifier: identifier).firstMatch
        XCTAssertTrue(row.exists && row.isEnabled)
        XCTAssertTrue(row.isHittable, "Die Filmzeile ist vor der Aktualisierung nicht bedienbar.")
        let window = app.windows.firstMatch
        let bounds = window.frame
        let mode = app.segmentedControls["content.list.mode"]
        let controls = app.buttons["content.controls.view"]
        let headerBottom = max(mode.frame.maxY, controls.exists ? controls.frame.maxY : bounds.minY)
        let search = app.textFields[movieID == watchedID ? "In Gesehen suchen" : "In Backlog suchen"]
        let overlays = [search, app.tabBars.firstMatch, app.keyboards.firstMatch]
            .compactMap { $0.exists ? $0.frame : nil }
        for candidates in [app.collectionViews, app.tables, app.scrollViews, lists] {
            let container = candidates.containing(.button, identifier: identifier).firstMatch
            guard container.exists else { continue }
            let button = container.buttons.matching(identifier: identifier).firstMatch
            guard button.exists, button.isEnabled, button.isHittable else { continue }
            let frame = container.frame
            let film = button.frame
            guard let drag = MovieLibraryPull(window: bounds, container: frame, row: film,
                                             headerBottom: headerBottom, overlays: overlays) else { continue }
            print("TMC-PR02-FIX13 Pull · \(style) · \(container.elementType) · Fläche \(frame) "
                  + "· Film \(film) · von \(drag.start) bis \(drag.end)")
            let origin = window.coordinate(withNormalizedOffset: .zero)
            let start = origin.withOffset(CGVector(dx: drag.start.x - bounds.minX, dy: drag.start.y - bounds.minY))
            let end = origin.withOffset(CGVector(dx: drag.end.x - bounds.minX, dy: drag.end.y - bounds.minY))
            start.press(forDuration: 0.1, thenDragTo: end)
            return
        }
        XCTFail("Keine freie Pull-Geste für \(style). Film \(row.frame), Fenster \(bounds), Unterkante \(headerBottom), Leisten \(overlays)")
    }
}

/// Window coordinates for one real refresh gesture. A compact row may be
/// much shorter than the pull. A poster can occupy only one grid column.
struct MovieLibraryPull {
    let start: CGPoint
    let end: CGPoint

    init?(window: CGRect, container: CGRect, row: CGRect, headerBottom: CGFloat, overlays: [CGRect]) {
        let column = container.intersection(window)
        guard !column.isEmpty, !column.isInfinite, !row.isEmpty, !row.isInfinite else { return nil }
        let top = max(column.minY, headerBottom)
        var bottom = column.maxY
        for overlay in overlays where overlay.intersects(column) {
            bottom = min(bottom, overlay.minY - 12)
        }
        guard bottom - top > 44 else { return nil }
        let area = CGRect(x: column.minX, y: top, width: column.width, height: bottom - top)
        let hit = row.intersection(area)
        guard !hit.isEmpty, hit.width >= 22, hit.height >= 22 else { return nil }
        let x = hit.midX
        let y = hit.minY + min(hit.height / 2, area.height * 0.15)
        let destination = area.minY + area.height * 0.9
        guard destination - y >= 88 else { return nil }
        start = CGPoint(x: x, y: y)
        end = CGPoint(x: x, y: destination)
    }
}

extension AppShellUITestCase {
    @MainActor
    func backDiagnostic(in app: XCUIApplication) -> String {
        let identifiers = app.descendants(matching: .any).matching(identifier: "shell.movies.back").count
        let labelled = app.navigationBars.buttons.matching(NSPredicate(format: "label == %@", "Filme")).count
        let list = app.segmentedControls["content.list.mode"]
        let listVisible = list.exists && list.isHittable
        let mounted = app.staticTexts["shell.fixture.detailInstanceCount"].label
        let presentation = app.staticTexts["shell.fixture.moviePresentation"].label
        let layout = app.staticTexts["shell.movies.layout"].label
        let empty = app.descendants(matching: .any).matching(identifier: "shell.movies.emptySelection").firstMatch
        let rating = app.buttons["rating.editor.open"].firstMatch
        return "Filmdetail · Kennungen=\(identifiers) · Filme in Navigation=\(labelled) · Liste bedienbar=\(listVisible)"
            + " · Spalte=\(presentation) · montierte Details=\(mounted)"
            + " · Layout=\(layout) · Navigationsleisten=\(app.navigationBars.count)"
            + " · Platzhalter=\(empty.exists) · Bewertungsaktion=\(rating.exists)"
    }
}
