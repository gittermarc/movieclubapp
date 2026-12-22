import Foundation
import XCTest

@MainActor
extension ThemeJourneyUITests {
    func visitClub(_ cinema: Cinema, announcement: String, in app: XCUIApplication) {
        visit("Club", tab: "club", cinema: cinema, in: app)
        let next = app.buttons["shell.club.next-night"]
        XCTAssertTrue(next.waitForExistence(timeout: 8))
        waitLabel("shell.fixture.artwork.state", equals: "success", in: app)
        XCTAssertEqual(app.buttons.matching(identifier: "shell.club.next-night").count, 1)
        XCTAssertEqual(next.label, announcement)
        for text in ["Ein langer Filmvorschlag aus dem Backlog", "Geplant", "Du hast zugesagt"] {
            XCTAssertTrue(next.label.contains(text), text)
        }
        record(.club, cinema, in: app)
        tapClub("next-night", in: app)
        XCTAssertTrue(app.navigationBars["Filmabend"].waitForExistence(timeout: 8))
        waitLabel("shell.fixture.clubPathCount", equals: "1", in: app)
        XCTAssertTrue(app.staticTexts["Isolierter Club-Termin 1"].waitForExistence(timeout: 5))
        closeMovieNight(in: app)
        waitLabel("shell.fixture.clubPathCount", equals: "0", in: app)
        XCTAssertTrue(next.waitForExistence(timeout: 5))
        XCTAssertEqual(next.label, announcement)
    }

    func visitCollection(_ cinema: Cinema, in app: XCUIApplication) {
        visit("Filme", tab: "movies", cinema: cinema, in: app)
        let picker = app.descendants(matching: .any).matching(identifier: "content.list.mode").firstMatch
        let watched = picker.buttons["Gesehen"]
        XCTAssertTrue(watched.wait(for: \.isSelected, toEqual: true, timeout: 8))
        waitLabel("content.list.resultCount", equals: "7 Filme", in: app)
        let sort = app.buttons["content.controls.filterSort"]
        if cinema == .redCarpet {
            XCTAssertTrue(sort.wait(for: \.isHittable, toEqual: true, timeout: 5))
            sort.tap()
            let order = app.buttons.matching(NSPredicate(format: "identifier == %@ OR label == %@",
                                                        "content.sort.titleAZ", "Titel A–Z")).firstMatch
            XCTAssertTrue(order.waitForExistence(timeout: 5))
            order.tap()
        }
        let sorted = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value == %@", "Ausgewählt: Titel A–Z"),
                                               object: sort)
        XCTAssertEqual(XCTWaiter.wait(for: [sorted], timeout: 5), .completed)
        waitLabel("content.list.resultCount", equals: "7 Filme", in: app)
        XCTAssertEqual(app.buttons["content.controls.view"].value as? String, "Details")

        let film = "53678330-A695-4141-A8AA-AB52404F08CA"
        let title = "Gemeinsam bewerteter Club-Film 1"
        let link = app.buttons["content.movie.open." + film]
        // A sort can retain the old leading row. Locate the first alphabetical film in this list only.
        if !link.wait(for: \.isHittable, toEqual: true, timeout: 3) {
            let list = app.descendants(matching: .any).matching(identifier: "content.movies.scroll").firstMatch
            XCTAssertTrue(list.waitForExistence(timeout: 5))
            revealInViewport(link, name: "PR12-Erster-Film", scroll: list, in: app, attempts: 10,
                             inset: sort, initiallyForward: false)
        }
        // Check the reading order inside the combined label, separate from the editor action.
        let label = link.label
        var start = label.startIndex
        for field in [title, "2030", "Von mir bewertet", "Gruppendurchschnitt aus den Kriterien", "6.7 von 10"] {
            guard let found = label.range(of: field, range: start..<label.endIndex) else {
                XCTFail("Fehlende oder vertauschte Angabe in der Filmzeile: \(field)")
                return
            }
            start = found.upperBound
        }
        record(.watched, cinema, in: app)
        visitRating(film: film, title: title, cinema: cinema, in: app)

        let backlog = picker.buttons["Backlog"]
        XCTAssertTrue(backlog.wait(for: \.isHittable, toEqual: true, timeout: 5))
        backlog.tap()
        waitLabel("content.list.resultCount", equals: "1 Film", in: app)
        XCTAssertTrue(backlog.isSelected)
        let entry = app.buttons["content.movie.open.5AD68207-8C90-4690-BD61-14A741EC5DCB"]
        XCTAssertTrue(entry.wait(for: \.isHittable, toEqual: true, timeout: 8))
        XCTAssertTrue(entry.label.contains("Lokaler Backlogfilm"))
        record(.backlog, cinema, in: app)
        watched.tap()
        waitLabel("content.list.resultCount", equals: "7 Filme", in: app)
    }

    private func visitRating(film: String, title: String, cinema: Cinema, in app: XCUIApplication) {
        let edit = app.buttons["rating.movie.open." + film]
        XCTAssertTrue(edit.wait(for: \.isHittable, toEqual: true, timeout: 5))
        XCTAssertTrue(edit.label.contains("Bewertung bearbeiten"))
        edit.tap()
        let close = app.buttons["rating.editor.close"]
        XCTAssertTrue(close.wait(for: \.isHittable, toEqual: true, timeout: 8))
        waitLabel("rating.flow.movieTitle", equals: title, in: app)
        XCTAssertTrue(app.textViews["rating.editor.comment"].waitForExistence(timeout: 5))
        record(.rating, cinema, in: app)
        close.tap()
        XCTAssertTrue(close.waitForNonExistence(timeout: 8))
        waitLabel("shell.fixture.selectedMovieID", equals: "none", in: app)
    }
}
