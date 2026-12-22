import XCTest

extension DisplaySettingsRelaunchUITests {
    @MainActor
    func testIndividualDriveInRestoresSurfaceAndFazitDespiteStaleYear() throws {
        let app = launchShell(arguments: ["-shell-ui-display-persistence"])
        let session = try XCTUnwrap(app.launchEnvironment["TMC_APP_SHELL_UI_SESSION_ID"])
        openDisplay(in: app)
        chooseDesign("driveIn", title: "Drive-In", in: app)
        selectFazit(in: app)
        let year = revealYearSwitch(in: app, phase: "DriveIn-Jahr")
        XCTAssertEqual(year.value as? String, "1")
        year.tap()
        expectSwitch(year, value: "0")
        expectDesign("Individuell", in: app, forward: false)
        waitLabel("shell.fixture.theme.resolved", equals: "driveIn-light", in: app)

        app.terminate()
        XCTAssertTrue(app.wait(for: .notRunning, timeout: 5))
        app.launchArguments.append("-shell-ui-stale-year")
        app.launch()
        XCTAssertTrue(app.staticTexts["shell.fixture.ready"].waitForExistence(timeout: 10))
        XCTAssertEqual(app.launchEnvironment["TMC_APP_SHELL_UI_SESSION_ID"], session)
        // No setting is applied on the second launch. Read before the first interaction.
        waitLabel("shell.fixture.theme.resolved", equals: "driveIn-light", in: app)
        openDisplay(in: app)
        expectDesign("Individuell", in: app, forward: true)
        expectPreview("Fazit", in: app)
        let restored = revealYearSwitch(in: app, phase: "DriveIn-Neustart")
        expectSwitch(restored, value: "0")
        restored.tap()
        expectSwitch(restored, value: "1")
        expectDesign("Drive-In", in: app, forward: false)
        waitLabel("shell.fixture.theme.resolved", equals: "driveIn-light", in: app)
    }

    @MainActor
    func testEveryLegacyDesignDropsCinemaSurfaceAndResetRestoresAverage() {
        let app = launchShell(arguments: ["-shell-ui-display-persistence"])
        openDisplay(in: app)
        chooseDesign("redCarpet", title: "Red Carpet", in: app)
        selectFazit(in: app)
        for (raw, title) in [("blockbuster", "Blockbuster"), ("filmNoir", "Film Noir"),
                             ("festivalCut", "Festival Cut"), ("neonNight", "Neon Night")] {
            chooseDesign(raw, title: title, in: app, forward: false)
            expectStandard(in: app)
            expectPreview("Fazit", in: app)
        }
        chooseDesign("driveIn", title: "Drive-In", in: app, forward: false)
        waitLabel("shell.fixture.theme.resolved", equals: "driveIn-light", in: app)
        let reset = app.buttons["Auf Standard zurücksetzen"]
        revealInViewport(reset, name: "Darstellung-Reset", scroll: appearanceList(in: app),
                         in: app, attempts: 25).tap()
        expectStandard(in: app)
        expectDesign("Individuell", in: app, forward: false)
        expectPreview("Bewertung", in: app)
        expectSwitch(revealYearSwitch(in: app, phase: "Reset-Jahr"), value: "1")
        XCTAssertFalse(app.buttons["appearance.storageRetry"].exists)
    }
}
