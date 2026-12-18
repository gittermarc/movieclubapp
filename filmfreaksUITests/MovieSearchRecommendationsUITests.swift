import XCTest

final class MovieSearchRecommendationsUITests: AppShellUITestCase {
    @MainActor
    func testReasonsBelongToTheirShelfAndVarietyIsReversibleWithoutAnotherRequest() {
        let app = launchRecommendations()
        let shelf = clubShelf(in: app)
        let reason = shelf.staticTexts["discover.club.951001.reason"]
        show(reason, name: "Quellen", in: app)
        XCTAssertEqual(reason.label, firstReason)
        let evidence = shelf.buttons["discover.club.951001.evidence"]
        show(evidence, name: "Belege", in: app)
        evidence.tap()
        waitValue(evidence, "Geöffnet")
        let genre = shelf.staticTexts["discover.club.951001.evidence.0"]
        show(genre, name: "Genre", in: app)
        XCTAssertTrue(genre.label.contains("Action"))
        show(evidence, name: "Belege-Schließen", in: app, returning: true)
        evidence.tap()
        waitValue(evidence, "Geschlossen")

        let choice = app.buttons["discover.club.variety"]
        show(choice, name: "Abwechslung", in: app, returning: true)
        waitValue(choice, "Aus")
        choice.tap()
        var different = initialOrder
        different.swapAt(1, 2)
        waitOrder(different, in: app)
        waitValue(choice, "Ein")
        XCTAssertTrue(choice.wait(for: \.isSelected, toEqual: true, timeout: 5))
        let other = shelf.staticTexts["discover.club.951003.reason"]
        show(other, name: "Zweite-Quelle", in: app)
        XCTAssertEqual(other.label, "TMDb empfiehlt den Film zu „Küstenlicht“")
        XCTAssertLessThan(reason.frame.minX, other.frame.minX)
        show(choice, name: "Normale-Reihenfolge", in: app, returning: true)
        choice.tap()
        waitOrder(initialOrder, in: app)
        waitValue(choice, "Aus")
        XCTAssertTrue(choice.wait(for: \.isSelected, toEqual: false, timeout: 5))
        waitProbe("subscriptions", "1", in: app)
        waitProbe("requests", "3", in: app)

        let popular = app.scrollViews["discover.shelf.popular"]
        let duplicate = popular.buttons["discover.movie.951001.details"]
        show(duplicate, name: "Andere-Reihe", in: app)
        XCTAssertTrue(duplicate.label.contains("Blaue Stunde"))
        XCTAssertFalse(duplicate.label.contains("Nachtzug"))
        XCTAssertFalse(popular.staticTexts["discover.club.951001.reason"].exists)
    }

    @MainActor
    func testTargetedDetailRevealsRecommendationsAndOrdinaryDetailStartsAtTheTop() {
        let app = launchRecommendations()
        openMore(951001, in: app)
        let detail = app.scrollViews["search.detail.scroll"]
        let target = detail.staticTexts["Am anderen Ufer"]
        assertRevealedByDetail(target, in: app)
        closeMore(in: app)
        waitProbe("details", "1", in: app)

        let ordinary = clubShelf(in: app).buttons["discover.movie.951001.details"]
        show(ordinary, name: "Normales-Detail", in: app, returning: true)
        ordinary.tap()
        waitLabel("search.detail.tagline", equals: "„Eine Reise beginnt.“", in: app)
        let title = detail.staticTexts["movie.metadata.hero.title"]
        assertRevealedByDetail(title, in: app)
        XCTAssertEqual(title.label, "Blaue Stunde")
        XCTAssertFalse(app.buttons["search.detail.recommendations.close"].exists)
    }

    @MainActor
    func testClosingAnUnfinishedTargetRejectsItsLateResultAndAnotherTargetCanBeEmpty() {
        let app = launchRecommendations(extra: ["-shell-ui-recommendations-hold"])
        openMore(951001, in: app)
        let loading = app.descendants(matching: .any).matching(identifier: probeID("loading")).firstMatch
        XCTAssertTrue(loading.waitForExistence(timeout: 5))
        closeMore(in: app)
        waitProbe("held", "1", in: app)
        let release = app.buttons[probeID("release")]
        XCTAssertTrue(release.wait(for: \.isHittable, toEqual: true, timeout: 5))
        release.tap()
        waitProbe("returned", "1", in: app)
        XCTAssertFalse(app.scrollViews["search.detail.scroll"].exists)
        openMore(951002, in: app)
        let detail = app.scrollViews["search.detail.scroll"]
        let message = detail.staticTexts["search.detail.recommendations.unavailable"]
        assertRevealedByDetail(message, in: app)
        XCTAssertTrue(message.label.contains("Derzeit keine weiteren Vorschläge verfügbar"))
        XCTAssertFalse(detail.staticTexts["Am anderen Ufer"].exists)
        closeMore(in: app)
        waitProbe("details", "2", in: app)
    }

    @MainActor
    func testDirectBacklogAcceptanceBringsTheThirteenthCandidateIntoTheClubShelf() {
        let app = launchRecommendations()
        let shelf = clubShelf(in: app)
        let add = shelf.buttons["discover.movie.951001.backlog"]
        show(add, name: "Backlog", in: app)
        XCTAssertTrue(add.isEnabled)
        add.tap()
        waitProbe("backlog", "951001", in: app)
        waitProbe("quick", "1", in: app)
        waitOrder(initialOrder.map { $0 + 1 }, in: app)
        XCTAssertTrue(add.waitForNonExistence(timeout: 5))
        XCTAssertFalse(shelf.staticTexts["discover.club.951001.reason"].exists)
        let successor = shelf.buttons["discover.movie.951002.backlog"]
        show(successor, name: "Nachrücken", in: app)
        XCTAssertTrue(successor.isEnabled)
        let choice = app.buttons["discover.club.variety"]
        show(choice, name: "Gleiche-Reihenfolge", in: app, returning: true)
        choice.tap()
        waitValue(choice, "Ein")
        waitLabel("discover.club.variety.message",
                  equals: "Mit den aktuellen Vorschlägen ergibt sich dieselbe Reihenfolge.", in: app)
        waitOrder(initialOrder.map { $0 + 1 }, in: app)
        waitProbe("requests", "3", in: app)
    }

    @MainActor
    func testNarrowMaximumTypeWrapsTheReasonAndKeepsActionsReachable() {
        let app = launchRecommendations(extra: ["-shell-ui-recommendations-narrow"])
        verifyNarrowCard(in: app)
    }

    @MainActor
    func testPersonalPerspectiveReturnsToClubWithQueryAndPopularAnchorIntact() {
        let app = launchShell(arguments: ["-shell-ui-recommendations", "-shell-ui-recommendations-personal"])
        selectTab("Entdecken", rawValue: "discover", in: app)
        XCTAssertTrue(app.scrollViews["discover.scroll"].waitForExistence(timeout: 5))
        waitLabel("shell.fixture.profileName", equals: "Shell-Profil Eins", in: app)
        let club = app.buttons["discover.club.perspective.club"]
        let personal = app.buttons["discover.club.perspective.personal"]
        // The two members' opposite ratings cancel. The first card has
        // two sources, followed by Küstenlicht's first suggestion.
        let expected = [951001, 951003, 951002] + Array(951004..<951013)
        waitOrder(expected, in: app)
        show(club, name: "Club-Vorgabe", in: app)
        XCTAssertTrue(club.isSelected)
        XCTAssertEqual(club.label, "Für euch empfohlen")
        waitProbe("requests", "3", in: app)
        verifyLeadingCard(951001, title: "Blaue Stunde", reason: firstReason, in: app)
        movePopularRow(in: app)
        verifyIndependentSearch(in: app)

        show(personal, name: "Persönliche-Auswahl", in: app, returning: true)
        XCTAssertEqual(personal.label, "Für dich empfohlen")
        personal.tap()
        waitOrder([951003], in: app)
        XCTAssertTrue(personal.wait(for: \.isSelected, toEqual: true, timeout: 5))
        verifyLeadingCard(951003, title: "Kleine Umwege", reason: "Vorgeschlagen zu „Küstenlicht“", in: app)
        XCTAssertFalse(clubShelf(in: app).buttons["discover.movie.951001.details"].exists)
        waitProbe("requests", "4", in: app)
        verifyIndependentSearch(in: app)

        show(club, name: "Club-Rückkehr", in: app, returning: true)
        club.tap()
        waitOrder(expected, in: app)
        XCTAssertTrue(club.wait(for: \.isSelected, toEqual: true, timeout: 5))
        verifyLeadingCard(951001, title: "Blaue Stunde", reason: firstReason, in: app)
        waitProbe("requests", "4", in: app)
        verifyPopularPosition(in: app)
        verifyIndependentSearch(in: app)
    }
}
