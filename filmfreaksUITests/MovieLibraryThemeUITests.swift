import XCTest

/// The regular pair is recorded in one session, without replacing the shell or its data.
final class MovieLibraryThemeUITests: MovieLibraryNavigationUITestCase {
    @MainActor
    func testBothCollectionsKeepAllLayoutsAcrossThemeChanges() {
        let app = launchLibraryScene()
        let controls = app.buttons["content.controls.view"]
        let originalContext = app.staticTexts["shell.fixture.activationID"].label
        let layouts = [("cards", "Details"), ("compactList", "Liste (kompakt)"), ("posterGrid", "Cover-Grid")]
        var current = "redCarpet"
        for (collection, movie, count) in [("Gesehen", watchedID, "2 Filme"), ("Backlog", backlogID, "1 Film")] {
            let mode = libraryMode(collection, in: app)
            if collection == "Backlog" { mode.tap() }
            waitLabel("content.list.resultCount", equals: count, in: app)
            for (layout, name) in layouts {
                if controls.value as? String != name {
                    chooseLibraryOption("content.view.\(layout)", menu: "view", label: name, in: app)
                }
                let prefix = layout == "posterGrid" ? "rating.movie.grid." : "content.movie.open."
                let entry = app.buttons[prefix + movie]
                let alternate = current == "redCarpet" ? "driveIn" : "redCarpet"
                for style in [current, alternate] {
                    if style != current { toggleTheme(to: style, in: app) }
                    expectValue(name, of: controls)
                    XCTAssertTrue(mode.isSelected)
                    waitLabel("content.list.resultCount", equals: count, in: app)
                    let watched = collection == "Gesehen"
                    expectLabel(watched ? "Lokaler Film" : "Lokaler Backlogfilm", on: entry)
                    expectLabel(watched ? "Gruppendurchschnitt aus den Kriterien" : "TMDb-Bewertung", on: entry)
                    XCTAssertTrue(entry.isHittable)
                    if watched { expectLabel("Meine Bewertung fehlt", on: entry) }
                    if layout == "cards" { captureLibrary(style, collection, in: app) }
                    waitLabel("shell.fixture.activationID", equals: originalContext, in: app)
                    waitLabel("shell.fixture.selectedMovieID", equals: "none", in: app)
                }
                current = alternate
            }
        }
    }

    @MainActor
    func testNarrowAccessibleLibraryWithLongTitleAndEmptyBacklog() {
        let app = launchLibraryScene("accessible")
        waitLabel("shell.fixture.width", equals: "320", in: app)
        let film = app.buttons["content.movie.open.\(watchedID)"]
        for style in ["redCarpet", "driveIn"] {
            if style == "driveIn" { toggleTheme(to: style, in: app) }
            waitLabel("content.list.resultCount", equals: "1 Film", in: app)
            expectLabel("Ein langer Titel für einen Abend am anderen Ende der Stadt", on: film)
            expectLabel("Von mir bewertet", on: film)
            XCTAssertFalse(film.label.contains("von 10"))
            XCTAssertFalse(film.label.contains("TMDb"))
            XCTAssertGreaterThanOrEqual(film.frame.height, 44)
            XCTAssertLessThanOrEqual(film.frame.width, 321)
            captureLibrary(style, "Schmal-AX3", in: app)
        }

        libraryMode("Backlog", in: app).tap()
        let empty = app.descendants(matching: .any).matching(identifier: "content.empty.emptySource").firstMatch
        for style in ["driveIn", "redCarpet"] {
            if style == "redCarpet" { toggleTheme(to: style, in: app) }
            waitLabel("content.list.resultCount", equals: "0 Filme", in: app)
            XCTAssertTrue(empty.waitForExistence(timeout: 5))
            XCTAssertTrue(film.waitForNonExistence(timeout: 5))
            XCTAssertTrue(libraryMode("Backlog", in: app).isSelected)
        }
    }
}
