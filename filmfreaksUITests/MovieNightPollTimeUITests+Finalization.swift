import CoreGraphics
import Foundation
import XCTest

@MainActor
extension MovieNightPollTimeUITests {
    func testLocalSaveAndContinueComparesTheAcceptedBallotButCannotCommitWithoutCloudAccess() {
        let app = launchAcceptance(phase: "poll-invitation")
        acceptanceAction("polls", in: app)
        let ids = publishOctoberPoll(days: [22, 23], in: app)
        let invitation = pendingInvitationIDs(in: app)
        tapDecision("yes", option: ids[1], expecting: "Passt", in: app)
        resolveAnswerDraft("Speichern und weiter", in: app)
        assertUnselectedComparison(ids, in: app)
        let sync = pollElement("finalize.sync", in: app)
        XCTAssertTrue(sync.waitForExistence(timeout: 5))
        XCTAssertTrue(sync.label.contains("Lokal gespeichert"), sync.label)
        XCTAssertTrue(sync.label.contains("Synchronisierung ausstehend"), sync.label)
        XCTAssertEqual(pendingInvitationIDs(in: app, answerWrites: 1), invitation)
        let leader = assertDateCard(ids[1], date: "23.10.2030, 20:00 Uhr", rank: 1,
            counts: "1 Ja · 0 Vielleicht · 0 Nein · 1 offen", best: true, in: app)
        let other = assertDateCard(ids[0], date: "22.10.2030, 20:00 Uhr", rank: 2,
            counts: "0 Ja · 0 Vielleicht · 0 Nein · 2 offen", in: app)
        XCTAssertLessThan(leader.frame.midY, other.frame.midY)
        chooseDate(ids[1], in: app)
        XCTAssertFalse(app.buttons["movieNight.poll.finalize.confirm"].isEnabled)
        XCTAssertFalse(app.buttons["movieNight.poll.finalize.submit"].exists)
        acceptanceStatus("eventCount", equals: "0", in: app)
        XCTAssertEqual(pendingInvitationIDs(in: app, answerWrites: 1), invitation)
        keepPollScreen("Lokale Annahme · Stimmenstand offen für Synchronisierung", in: app)
    }

    func testLastDateStaysSelectedAcrossThemesAndNarrowMaximumText() {
        let app = launchShell(arguments: [
            "-shell-ui-planning", "-shell-ui-calendar-viewport", "-planning-reduce-motion",
            "-planning-reduce-transparency", "-planning-increase-contrast", "-shell-ui-night-theme", "redCarpet"
        ])
        waitLabel("shell.fixture.theme.resolved", equals: "redCarpet-dark", in: app)
        openGlobalDestination("polls", navigationTitle: "Abstimmungen", in: app)
        let ids = publishOctoberPoll(days: [22, 23, 24], in: app)
        requestDateComparison(in: app)
        assertUnselectedComparison(ids, in: app)
        let last = assertDateCard(ids[2], date: "24.10.2030, 20:00 Uhr", rank: 1,
            counts: "0 Ja · 0 Vielleicht · 0 Nein · 2 offen", tied: true, in: app)
        chooseDate(ids[2], in: app)
        let position = last.frame.midY
        keepPollScreen("Red Carpet · Letzte von drei gleichrangigen Karten", in: app)
        app.buttons["shell.fixture.night.theme"].tap()
        waitLabel("shell.fixture.theme.resolved", equals: "driveIn-light", in: app)
        XCTAssertTrue(last.isSelected && last.isHittable)
        XCTAssertEqual(last.frame.midY, position, accuracy: 3)
        let strip = "shell.fixture.planning.controls"
        tapFixtureButton("shell.fixture.planning.narrow", strip: strip, in: app)
        tapFixtureButton("shell.fixture.planning.text", strip: strip, in: app)
        XCTAssertEqual(app.buttons["shell.fixture.planning.text"].value as? String, "large")
        let scroll = app.scrollViews["movieNight.poll.finalize"]
        XCTAssertGreaterThan(scroll.frame.width, 0)
        XCTAssertLessThanOrEqual(scroll.frame.width, 321)
        XCTAssertTrue(last.isSelected)
        for id in ids {
            let control = app.buttons["movieNight.poll.finalize.option." + id]
            XCTAssertGreaterThanOrEqual(control.frame.minX, scroll.frame.minX - 1)
            XCTAssertLessThanOrEqual(control.frame.maxX, scroll.frame.maxX + 1)
            XCTAssertGreaterThanOrEqual(control.frame.width, 44)
            XCTAssertGreaterThanOrEqual(control.frame.height, 44)
            XCTAssertEqual(control.isSelected, id == ids[2])
        }
        tapForm("finalize.names." + ids[2], in: app)
        let own = pollElement("finalize.member.\(ids[2]).322334E4-7671-4443-B50B-D159BEE8EC05", in: app)
        XCTAssertTrue(own.waitForExistence(timeout: 5))
        exposeInput(own, in: app)
        XCTAssertTrue(own.label.contains("Shell-Profil Eins"), own.label)
        XCTAssertEqual(own.value as? String, "Offen")
        XCTAssertGreaterThanOrEqual(own.frame.minX, scroll.frame.minX - 1)
        XCTAssertLessThanOrEqual(own.frame.maxX, scroll.frame.maxX + 1)
        XCTAssertTrue(last.isSelected)
        keepPollScreen("Drive-In · 320 pt · AX5 · Namen und gewählter Termin", in: app)
        reviewSelectedDate("24.10.2030, 20:00 Uhr", in: app)
        keepPollScreen("Drive-In · 320 pt · AX5 · Bestätigung", in: app)
    }
}
