import XCTest

final class MovieNightAdaptiveUITests: AppShellLayoutUITestCase {
    private let firstEvent = "7F000000-0000-4000-8000-000000000001"
    private let firstMovie = "Lokaler Planungsfilm 1 – Ein sehr langer Filmtitel für schmale Fenster und große Schrift"

    @MainActor
    func testCalendarKeepsDayEventsContextAndEventOpeningAcrossGridAgendaAndTextChanges() {
        let app = launchPlanning(arguments: ["-shell-ui-calendar-viewport"])
        XCUIDevice.shared.orientation = .landscapeLeft
        defer { XCUIDevice.shared.orientation = .portrait }
        openGlobalDestination("Kalender", navigationTitle: "Kalender", in: app)
        XCTAssertTrue(element("movieNight.calendar.grid", in: app).waitForExistence(timeout: 8))
        let identity = app.staticTexts["shell.fixture.storeIdentity"].label
        XCTAssertFalse(identity.isEmpty)
        let event = app.buttons["movieNight.calendar.event.\(firstEvent)"]
        revealCalendarEvent(event, in: app, phase: "Kalender-Raster")
        planningAction("narrow", in: app)
        XCTAssertTrue(element("movieNight.calendar.agenda", in: app).waitForExistence(timeout: 5))
        XCTAssertTrue(event.exists)
        planningAction("wide", in: app)
        XCTAssertTrue(element("movieNight.calendar.grid", in: app).waitForExistence(timeout: 5))
        planningAction("text", in: app)
        XCTAssertTrue(element("movieNight.calendar.agenda", in: app).exists)
        assertCalendarSpace(in: app)
        revealCalendarEvent(event, in: app, phase: "Kalender-Agenda")
        event.tap()
        XCTAssertTrue(app.navigationBars["Filmabend"].waitForExistence(timeout: 5))
        viewportEvidence("Kalender-Detail", in: app)
        XCTAssertTrue(app.staticTexts[firstMovie].exists)
        // All three events share a film. Check the first event's own note too.
        let detail = app.scrollViews["movieNight.detail.scroll"]
        XCTAssertTrue(detail.staticTexts["Lokaler Filmabend 1 mit vollständiger Beschriftung"].exists)
        XCTAssertEqual(app.staticTexts["shell.fixture.storeIdentity"].label, identity)
    }

    @MainActor
    func testNormalAndReducedMotionShowTheSameSingleCandidateAndKeepAgainAndProposalReachable() {
        for reduced in [false, true] {
            let app = launchPlanning(arguments: ["-planning-single-candidate"]
                + (reduced ? ["-planning-reduce-motion"] : []))
            openGlobalDestination("Roulette", navigationTitle: "Filmroulette", in: app)
            let spin = app.buttons["movieNight.roulette.spin"]
            seek(spin, in: app, section: "roulette")
            spin.tap()
            if reduced {
                let stage = element("movieNight.roulette.quietStage", in: app)
                XCTAssertTrue(stage.waitForExistence(timeout: 5))
                XCTAssertFalse(element("movieNight.roulette.animatedStage", in: app).exists)
            }
            let title = app.staticTexts["movieNight.roulette.result.title"]
            XCTAssertTrue(title.waitForExistence(timeout: 8))
            XCTAssertEqual(title.label, firstMovie)
            XCTAssertFalse(app.buttons["movieNight.roulette.removeWinner"].exists)
            let again = app.buttons["movieNight.roulette.again"]
            seek(again, in: app, section: "roulette")
            XCTAssertGreaterThanOrEqual(again.frame.height, 44)
            again.tap()
            XCTAssertTrue(title.waitForNonExistence(timeout: 2))
            XCTAssertTrue(title.waitForExistence(timeout: 8))
            XCTAssertEqual(title.label, firstMovie)
            let propose = app.buttons["movieNight.roulette.propose"]
            seek(propose, in: app, section: "roulette", upward: false)
            propose.tap()
            XCTAssertTrue(app.navigationBars["Filmabend vorschlagen"].waitForExistence(timeout: 5))
        }
    }

    @MainActor
    func testCalendarMonthActionsStayReachableWithMaximumTextOpaqueSurfacesAndContrast() {
        let app = launchPlanning(arguments: ["-planning-large-text", "-planning-reduce-motion",
            "-planning-reduce-transparency", "-planning-increase-contrast", "-shell-ui-long-layout-context"])
        openGlobalDestination("Kalender", navigationTitle: "Kalender", in: app)
        let next = app.buttons["movieNight.calendar.next"]
        seek(next, in: app, section: "calendar")
        XCTAssertGreaterThanOrEqual(next.frame.height, 44)
        next.tap()
        let today = app.buttons["movieNight.calendar.today"]
        seek(today, in: app, section: "calendar")
        XCTAssertTrue(today.isEnabled)
        today.tap()
        XCTAssertTrue(element("movieNight.calendar.agenda", in: app).exists)
        XCTAssertTrue(app.buttons["movieNight.calendar.propose"].isHittable)
    }

    @MainActor
    func testNarrowAccessibilityAgendaSelectsAnEmptyDayWithoutChangingContext() {
        let app = launchPlanning(arguments: ["-planning-large-text", "-shell-ui-calendar-viewport"])
        openGlobalDestination("Kalender", navigationTitle: "Kalender", in: app)
        planningAction("narrow", in: app)
        let identity = app.staticTexts["shell.fixture.storeIdentity"].label
        XCTAssertFalse(identity.isEmpty)
        let scroll = app.scrollViews["movieNight.calendar.scroll"]
        XCTAssertTrue(element("movieNight.calendar.agenda", in: app).waitForExistence(timeout: 5))
        let event = app.buttons["movieNight.calendar.event.\(firstEvent)"]
        revealCalendarEvent(event, in: app, phase: "FIX15-Agenda-Termin")
        XCTAssertGreaterThan(scroll.frame.width, 0)
        XCTAssertLessThanOrEqual(scroll.frame.width, 321, "Die Agenda muss im schmalen Rahmen bleiben.")
        XCTAssertTrue(event.exists)
        let rows = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "movieNight.calendar.event."))
        XCTAssertEqual(rows.count, 2)
        XCTAssertEqual(Set(rows.allElementsBoundByIndex.map { $0.identifier }).count, 2)
        let picker = app.buttons["movieNight.calendar.dayPicker"]
        XCTAssertTrue(scroll.waitForExistence(timeout: 5))
        revealInViewport(picker, name: "FIX15-Agenda-Datum", scroll: scroll, in: app,
                         attempts: 40, inset: element("movieNight.planning.section", in: app),
                         initiallyForward: false)
        XCTAssertTrue(picker.exists)
        XCTAssertTrue(picker.isHittable)
        picker.tap()
        // The calendar fixture starts on 18 October 2030. Its first day
        // is empty regardless of when the test runner crosses midnight.
        let option = app.buttons["movieNight.calendar.dayOption.1"]
        XCTAssertTrue(option.waitForExistence(timeout: 5))
        XCTAssertTrue(option.isHittable)
        option.tap()
        XCTAssertTrue(event.waitForNonExistence(timeout: 5))
        XCTAssertEqual(rows.count, 0)
        XCTAssertEqual(app.staticTexts["shell.fixture.storeIdentity"].label, identity)
        XCTAssertTrue(picker.exists)
    }

    @MainActor
    func testRemovingWinnerAndAGroupChangeDuringTheNextSpinDoNotReuseTheOldResult() {
        let app = launchPlanning(arguments: ["-planning-reduce-motion"])
        openGlobalDestination("Roulette", navigationTitle: "Filmroulette", in: app)
        let spin = app.buttons["movieNight.roulette.spin"]
        seek(spin, in: app, section: "roulette")
        spin.tap()
        let title = app.staticTexts["movieNight.roulette.result.title"]
        XCTAssertTrue(title.waitForExistence(timeout: 8))
        let oldTitle = title.label
        let remove = app.buttons["movieNight.roulette.removeWinner"]
        seek(remove, in: app, section: "roulette")
        remove.tap()
        XCTAssertTrue(title.waitForNonExistence(timeout: 2))
        XCTAssertTrue(title.waitForExistence(timeout: 8))
        XCTAssertNotEqual(title.label, oldTitle)
        let again = app.buttons["movieNight.roulette.again"]
        seek(again, in: app, section: "roulette")
        again.tap()
        fixtureAction("group", in: app)
        waitLabel("shell.fixture.groupID", equals: "shell-ui-group-b", in: app)
        openGlobalDestination("Roulette", navigationTitle: "Filmroulette", in: app)
        XCTAssertFalse(title.waitForExistence(timeout: 4))
        seek(spin, in: app, section: "roulette")
        XCTAssertTrue(spin.isEnabled)
    }

    @MainActor
    private func revealCalendarEvent(_ event: XCUIElement, in app: XCUIApplication, phase: String) {
        let scroll = app.scrollViews["movieNight.calendar.scroll"]
        let picker = element("movieNight.planning.section", in: app)
        let found = scroll.waitForExistence(timeout: 5)
        if !found { viewportEvidence("\(phase)-Liste", in: app) }
        XCTAssertTrue(found, "Kalender fehlt.")
        revealInViewport(event, name: phase, scroll: scroll, in: app, attempts: 40, inset: picker)
        viewportEvidence(phase, in: app)
        XCTAssertTrue(event.exists)
        XCTAssertTrue(event.isHittable)
    }

    @MainActor
    private func assertCalendarSpace(in app: XCUIApplication) {
        let picker = element("movieNight.planning.section", in: app)
        let scroll = app.scrollViews["movieNight.calendar.scroll"]
        XCTAssertTrue(picker.waitForExistence(timeout: 5))
        XCTAssertTrue(scroll.waitForExistence(timeout: 5))
        viewportLog("Kalender-Maximalschrift", scroll: scroll, inset: picker, in: app)
        viewportEvidence("Kalender-Maximalschrift", in: app)
        let header = element("shell.header", in: app)
        XCTAssertTrue(header.exists)
        let window = app.windows.firstMatch.frame
        XCTAssertGreaterThan(window.width, window.height, "Der Kalender muss im Querformat geprüft werden.")
        let bounds = scroll.frame.intersection(window)
        var bottom = bounds.maxY
        let tabs = app.tabBars.firstMatch
        if tabs.exists, tabs.frame.minY > window.midY {
            bottom = min(bottom, tabs.frame.minY)
        }
        // Always log both measurements, even if the first assertion fails.
        let navigation = app.navigationBars.firstMatch
        XCTAssertTrue(navigation.exists)
        let top = max(picker.frame.maxY, bounds.minY, header.frame.maxY, navigation.frame.maxY)
        print("TMC-FIX03 Kalender-Maximalschrift Menü=\(picker.frame) Kopf=\(header.frame) "
              + "oben=\(top) unten=\(bottom) frei=\(bottom - top)")
        XCTAssertTrue(picker.isHittable)
        XCTAssertGreaterThanOrEqual(picker.frame.width, 44)
        XCTAssertGreaterThanOrEqual(picker.frame.height, 44)
        XCTAssertGreaterThan(bottom - top, 44, "Unter der Bereichswahl fehlt Platz für die Kalendergeste.")
        XCTAssertFalse(picker.frame.intersects(header.frame.insetBy(dx: 1, dy: 1)))
        assertContext(in: app)
        if picker.frame.minY < header.frame.minY {
            XCTAssertTrue(navigation.frame.intersects(picker.frame))
        } else if picker.frame.minY < header.frame.maxY {
            XCTAssertLessThanOrEqual(picker.frame.maxY, header.frame.maxY + 1)
            XCTAssertFalse(picker.frame.intersects(navigation.frame))
        }
        for id in ["movieNight.planning.reminders", "movieNight.calendar.propose"] {
            let action = app.buttons[id]
            XCTAssertTrue(action.exists && action.isHittable, "Aktion in der Navigation fehlt: \(id)")
            XCTAssertFalse(action.frame.intersects(picker.frame.insetBy(dx: 1, dy: 1)))
        }
    }

    @MainActor
    private func launchPlanning(arguments: [String] = []) -> XCUIApplication {
        launchShell(arguments: ["-shell-ui-planning"] + arguments)
    }

    @MainActor
    private func planningAction(_ name: String, in app: XCUIApplication) {
        tapFixtureButton("shell.fixture.planning.\(name)", strip: "shell.fixture.planning.controls", in: app)
    }

    @MainActor
    private func seek(_ target: XCUIElement, in app: XCUIApplication, section: String, upward: Bool = true) {
        let scroll = app.scrollViews["movieNight.\(section).scroll"]
        guard scroll.waitForExistence(timeout: 5) else {
            XCTFail("Planungsbereich fehlt: \(section)")
            return
        }
        let picker = element("movieNight.planning.section", in: app)
        revealByScrolling(target, in: app, attempts: 40, initiallyForward: upward,
                          scroll: scroll, inset: picker)
    }
}
