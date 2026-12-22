import CoreGraphics
import Foundation
import UIKit
import XCTest

@MainActor
extension MovieNightPollTimeUITests {
    func testOpenDatesUndoAndWideComparisonKeepEachDraftThroughResize() {
        let app = launchShell(arguments: [
            "-shell-ui-planning", "-shell-ui-calendar-viewport", "-planning-reduce-motion",
            "-planning-reduce-transparency", "-planning-increase-contrast", "-shell-ui-night-theme", "redCarpet"
        ])
        waitLabel("shell.fixture.theme.resolved", equals: "redCarpet-dark", in: app)
        openGlobalDestination("polls", navigationTitle: "Abstimmungen", in: app)
        let ids = publishOctoberPoll(days: [22, 23, 24, 25], in: app)
        tapDecision("no", option: ids[0], expecting: "Passt nicht", in: app)
        tapDecision("maybe", option: ids[1], expecting: "Vielleicht", in: app)
        let allOpen = app.buttons["movieNight.poll.allOpen"]
        XCTAssertTrue(allOpen.label.contains("Alle offenen Termine passen"))
        tapForm("allOpen", in: app, forward: false)
        assertDraft(ids, values: ["Passt nicht", "Vielleicht", "Passt", "Passt"], in: app)
        waitLabel("movieNight.poll.progress", equals: "4 von 4 beantwortet · Entwurf", in: app)
        let undo = app.buttons["movieNight.poll.undoAllOpen"]
        XCTAssertTrue(undo.isHittable)
        XCTAssertTrue(undo.label.contains("Rückgängig"))
        tapForm("undoAllOpen", in: app)
        assertDraft(ids, values: ["Passt nicht", "Vielleicht", "Offen", "Offen"], in: app)
        waitLabel("movieNight.poll.progress", equals: "2 von 4 beantwortet · Entwurf", in: app)
        tapForm("allOpen", in: app)
        tapDecision("no", option: ids[2], expecting: "Passt nicht", in: app)
        XCTAssertFalse(undo.exists)
        let values = ["Passt nicht", "Vielleicht", "Passt nicht", "Passt"]
        let anchor = app.buttons["movieNight.poll.choice.no.\(ids[2])"]
        exposeInput(anchor, in: app)
        let position = anchor.frame.midY
        keepPollScreen("Red Carpet · Einzelwahl nach Sammelaktion", in: app)
        app.buttons["shell.fixture.night.theme"].tap()
        waitLabel("shell.fixture.theme.resolved", equals: "driveIn-light", in: app)
        XCTAssertTrue(anchor.isHittable)
        XCTAssertEqual(anchor.frame.midY, position, accuracy: 3)
        assertDraft(ids, values: values, in: app)

        if UIDevice.current.userInterfaceIdiom == .pad {
            checkWideTable(for: ids, in: app)
            assertDraft(ids, values: values, in: app)
        } else {
            XCTAssertFalse(app.buttons["movieNight.poll.compare"].exists)
        }
        checkNarrowAnswers(for: ids, in: app)
    }

    private func assertDraft(_ ids: [String], values: [String], in app: XCUIApplication) {
        XCTAssertEqual(ids.count, values.count)
        for (id, value) in zip(ids, values) {
            assertAnswer(id, equals: value, in: app)
            assertCounts(id, equalTo: "0 Ja · 0 Vielleicht · 0 Nein · 2 offen", in: app)
        }
        XCTAssertTrue(app.buttons["movieNight.poll.saveAnswers"].isEnabled)
    }

    private func checkWideTable(for ids: [String], in app: XCUIApplication) {
        defer { XCUIDevice.shared.orientation = .portrait }
        XCUIDevice.shared.orientation = .landscapeLeft
        let compare = app.buttons["movieNight.poll.compare"]
        XCTAssertTrue(compare.waitForExistence(timeout: 5))
        XCTAssertTrue(compare.label.contains("Als Tabelle vergleichen"))
        tapForm("compare", in: app, forward: false)
        waitLabel("movieNight.poll.matrix", equals: "Gespeicherte Antworten", in: app)
        XCTAssertTrue(compare.label.contains("Zurück zu den Antworten"))
        XCTAssertFalse(app.buttons["movieNight.poll.choice.no.\(ids[0])"].exists)
        let table = app.scrollViews["movieNight.poll.matrixScroll"]
        let cells = table.descendants(matching: .any).matching(NSPredicate(
            format: "identifier BEGINSWITH %@", "movieNight.poll.matrixCell."))
        XCTAssertEqual(cells.count, ids.count * 2)
        let own = "322334E4-7671-4443-B50B-D159BEE8EC05"
        let first = pollElement("matrixCell.\(ids[0]).\(own)", in: app)
        exposeInput(first, in: app)
        XCTAssertTrue(first.label.contains("Shell-Profil Eins"), first.label)
        XCTAssertTrue(first.label.contains("22.10.2030, 20:00 Uhr"), first.label)
        XCTAssertEqual(first.value as? String, "Offen")
        keepPollScreen("Drive-In · Tabelle zeigt nur gespeicherte Stimmen", in: app)
        tapForm("compare", in: app, forward: false)
        XCTAssertTrue(table.waitForNonExistence(timeout: 5))
    }

    private func checkNarrowAnswers(for ids: [String], in app: XCUIApplication) {
        let strip = "shell.fixture.planning.controls"
        tapFixtureButton("shell.fixture.planning.narrow", strip: strip, in: app)
        tapFixtureButton("shell.fixture.planning.text", strip: strip, in: app)
        XCTAssertEqual(app.buttons["shell.fixture.planning.text"].value as? String, "large")
        let scroll = app.scrollViews["movieNight.poll.detail"]
        XCTAssertGreaterThan(scroll.frame.width, 0)
        XCTAssertLessThanOrEqual(scroll.frame.width, 321)
        XCTAssertTrue(app.buttons["movieNight.poll.compare"].waitForNonExistence(timeout: 5))
        assertAnswer(ids[0], equals: "Passt nicht", in: app)
        tapDecision("yes", option: ids[0], expecting: "Passt", in: app)
        assertDraft(ids, values: ["Passt", "Vielleicht", "Passt nicht", "Passt"], in: app)
        for choice in ["yes", "maybe", "no", "open"] {
            let frame = app.buttons["movieNight.poll.choice.\(choice).\(ids[0])"].frame
            XCTAssertGreaterThanOrEqual(frame.minX, scroll.frame.minX - 1)
            XCTAssertLessThanOrEqual(frame.maxX, scroll.frame.maxX + 1)
            XCTAssertGreaterThanOrEqual(frame.height, 44)
            XCTAssertGreaterThanOrEqual(frame.width, 44)
        }
        assertPinnedAction(app.buttons["movieNight.poll.saveAnswers"], in: app)
        keepPollScreen("Drive-In · 320 pt · AX5 · Direkte Antworten", in: app)
    }
}
