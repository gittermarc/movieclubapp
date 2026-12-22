import XCTest

final class MovieDetailThemeUITests: MovieDetailHierarchyUITestCase {
    @MainActor
    func testSameMovieWithBackdropInBothHosts() {
        compareHosts(artwork: true)
    }

    @MainActor
    func testSameMovieWithoutBackdropInBothHosts() {
        compareHosts(artwork: false)
    }

    @MainActor
    private func compareHosts(artwork: Bool) {
        let flags = artwork ? ["-rating-ui-detail-artwork"] : ["-rating-ui-reduce-transparency"]
        let app = launchCinema("redCarpet", extra: flags)
        let scene = artwork ? "Mit-Backdrop" : "Ohne-Bild"
        for route in ["Collection", "Search"] {
            openDetail(route, in: app)
            let styles = route == "Collection" ? ["redCarpet", "driveIn"] : ["driveIn", "redCarpet"]
            for style in styles {
                if style == styles.last { inspectionAction("changeTheme", in: app) }
                checkHost(style, artwork: artwork, in: app)
                let title = app.staticTexts["movie.metadata.hero.title"]
                XCTAssertEqual(title.label, "Filmgeschichten")
                XCTAssertTrue(app.descendants(matching: .any)["movie.metadata.hero.rating.TMDb"].exists)
                if route == "Collection" {
                    XCTAssertTrue(app.buttons["rating.editor.open"].exists)
                } else {
                    XCTAssertTrue(app.descendants(matching: .any)["search.detail.membership"].label.contains("Gesehen"))
                    XCTAssertFalse(app.buttons["search.detail.add.watched"].isEnabled)
                    XCTAssertFalse(app.buttons["search.detail.add.backlog"].isEnabled)
                }
                attachScreenshot("TMC-Themes-PR08-\(style)-\(route)-\(scene)", in: app)
                if style == styles.first {
                    inspectionAction("capture", in: app)
                    assertInspection("Ausgangszustand gesichert", in: app)
                } else {
                    inspectionAction("compare", in: app)
                    assertInspection("Filme, Bewertungen und Entwürfe unverändert", in: app)
                }
            }
            if route == "Collection" {
                let addDate = app.buttons["movie.detail.watched.addDate"]
                detailReveal(addDate, in: app)
                XCTAssertTrue(app.staticTexts["movie.detail.watched.unknownDate"].exists)
                addDate.tap()
                let cancel = app.buttons["movie.detail.watched.editor.cancel"]
                XCTAssertTrue(cancel.waitForExistence(timeout: 5))
                cancel.tap()
                XCTAssertTrue(cancel.waitForNonExistence(timeout: 5))
                XCTAssertTrue(app.staticTexts["movie.detail.watched.unknownDate"].exists)
            }
            returnToGallery(in: app)
        }
    }

    @MainActor
    func testPersonSheetsAndProvidersReturnToTheirOwnFilm() {
        let app = launchCinema("redCarpet", extra: ["-rating-ui-detail-artwork"])
        for route in ["Collection", "Search"] {
            openDetail(route, in: app)
            let styles = route == "Collection" ? ["redCarpet", "driveIn"] : ["driveIn", "redCarpet"]
            checkHost(styles[0], artwork: true, in: app)
            let provider = app.descendants(matching: .any)
                .matching(NSPredicate(format: "label == %@", "Teststream")).firstMatch
            revealPart(provider, in: app)
            let country = route == "Collection" ? "movie.detail.providers.country" : "search.detail.providers.country"
            XCTAssertTrue(app.buttons[country].exists)
            let cast = app.buttons["movie.detail.disclosure.cast"]
            revealPart(cast, in: app)
            cast.tap()
            let person = app.buttons["movie.detail.person.910100"]
            for style in styles {
                if style == styles.last { inspectionAction("changeTheme", in: app) }
                checkHost(style, artwork: true, in: app)
                revealPart(person, in: app)
                person.tap()
                let name = app.staticTexts["detail.person.name"]
                XCTAssertTrue(name.waitForExistence(timeout: 5))
                XCTAssertEqual(name.label, "Erste Testperson")
                XCTAssertTrue(app.staticTexts["detail.person.role"].label.contains("Die Restauratorin"))
                XCTAssertFalse(app.staticTexts["detail.person.error"].exists)
                attachScreenshot("TMC-Themes-PR08-\(style)-\(route)-Person", in: app)
                let done = app.buttons["detail.person.done"]
                XCTAssertTrue(done.waitForExistence(timeout: 5))
                done.tap()
                XCTAssertTrue(done.waitForNonExistence(timeout: 5))
                XCTAssertEqual(cast.value as? String, "Ausgeklappt")
                XCTAssertTrue(person.exists)
            }
            returnToGallery(in: app)
        }
    }
}
