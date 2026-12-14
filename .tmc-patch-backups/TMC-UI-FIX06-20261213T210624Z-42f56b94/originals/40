import XCTest

final class MovieNightAdaptiveUITests: AppShellLayoutUITestCase {
    private let firstEvent = "7F000000-0000-4000-8000-000000000001"
    private let firstMovie = "Lokaler Planungsfilm 1 – Ein sehr langer Filmtitel für schmale Fenster und große Schrift"

    @MainActor
    func testCalendarKeepsDayEventsContextAndEventOpeningAcrossGridAgendaAndTextChanges() {
        let app = launchPlanning()
        XCUIDevice.shared.orientation = .landscapeLeft
        defer { XCUIDevice.shared.orientation = .portrait }
        openGlobalDestination("Kalender", navigationTitle: "Kalender", in: app)
        XCTAssertTrue(element("movieNight.calendar.grid", in: app).waitForExistence(timeout: 8))
        let identity = app.staticTexts["shell.fixture.storeIdentity"].label
        let event = app.buttons["movieNight.calendar.event.\(firstEvent)"]
        seek(event, in: app, section: "calendar")
        planningAction("narrow", in: app)
        XCTAssertTrue(element("movieNight.calendar.agenda", in: app).waitForExistence(timeout: 5))
        XCTAssertTrue(event.exists)
        planningAction("wide", in: app)
        XCTAssertTrue(element("movieNight.calendar.grid", in: app).waitForExistence(timeout: 5))
        planningAction("text", in: app)
        XCTAssertTrue(element("movieNight.calendar.agenda", in: app).exists)
        seek(event, in: app, section: "calendar")
        event.tap()
        XCTAssertTrue(app.navigationBars["Filmabend"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts[firstMovie].exists)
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
        let app = launchPlanning(arguments: ["-planning-large-text"])
        openGlobalDestination("Kalender", navigationTitle: "Kalender", in: app)
        planningAction("narrow", in: app)
        let identity = app.staticTexts["shell.fixture.storeIdentity"].label
        let event = app.buttons["movieNight.calendar.event.\(firstEvent)"]
        seek(event, in: app, section: "calendar")
        XCTAssertTrue(event.exists)
        let picker = app.buttons["movieNight.calendar.dayPicker"]
        seek(picker, in: app, section: "calendar", upward: false)
        picker.tap()
        let day = Calendar.current.component(.day, from: Date()) == 1 ? 2 : 1
        let option = app.buttons["movieNight.calendar.dayOption.\(day)"]
        XCTAssertTrue(option.waitForExistence(timeout: 5))
        XCTAssertTrue(option.isHittable)
        option.tap()
        XCTAssertTrue(event.waitForNonExistence(timeout: 5))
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
    private func launchPlanning(arguments: [String] = []) -> XCUIApplication {
        launchShell(arguments: ["-shell-ui-planning"] + arguments)
    }

    @MainActor
    private func planningAction(_ name: String, in app: XCUIApplication) {
        let button = app.buttons["shell.fixture.planning.\(name)"]
        let controls = app.scrollViews["shell.fixture.planning.controls"]
        for _ in 0..<6 {
            if button.isHittable { button.tap(); return }
            controls.swipeRight()
        }
        for _ in 0..<8 {
            if button.isHittable { button.tap(); return }
            controls.swipeLeft()
        }
        XCTFail("Lokale Planungsaktion nicht erreichbar: \(name)")
    }

    @MainActor
    private func seek(_ target: XCUIElement, in app: XCUIApplication, section: String, upward: Bool = true) {
        let direct = app.scrollViews["movieNight.\(section).scroll"]
        let scroll = direct.exists ? direct : app.scrollViews.allElementsBoundByIndex.filter(\.isHittable)
            .max { $0.frame.height < $1.frame.height } ?? app
        for _ in 0..<40 {
            if target.exists && target.isHittable { return }
            if upward { scroll.swipeUp() } else { scroll.swipeDown() }
        }
        XCTFail("Planungscontrol nicht erreichbar: \(target.identifier)")
    }
}
