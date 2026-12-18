import CoreGraphics
import Foundation
import XCTest

/// The edit form has 16 points of horizontal padding around the cards.
/// A control can consume a drag before the surrounding ScrollView sees it.
struct MovieNightFormGesture {
    private var previousY: CGFloat?
    private var stalls = 0

    mutating func adjust(_ step: NightActionScroll.Step, in area: CGRect,
                         target: CGRect) -> NightActionScroll.Step {
        let y = target.isEmpty ? nil : target.midY - area.minY
        if let y, let previousY, abs(y - previousY) < 2 {
            stalls += 1
        } else {
            stalls = 0
        }
        previousY = y
        // Change both the column and the starting height if the target
        // did not move. Never drag through the date or time controls.
        let margins: [CGFloat] = [12, 8, 14]
        let fractions: [CGFloat] = [0.78, 0.46, 0.62]
        let lane = stalls % margins.count
        let length = min(abs(step.travel), max(24, area.height * fractions[lane]))
        return NightActionScroll.Step(x: area.width - margins[lane],
                                      travel: step.travel < 0 ? -length : length, fast: false)
    }
}

/// Each route has a different scroll owner. The pinned action stays outside it.
enum MovieNightViewport: String {
    case club = "Club"
    case detail = "Filmabend"
    case edit = "Filmabend bearbeiten"
    case picker = "Film auswählen"
    case poll = "Filmabstimmung"

    static func area(window: CGRect, scroll: CGRect, top: CGFloat, tabs: CGRect?,
                     save: CGRect?) -> CGRect? {
        guard let visible = ShellViewportGesture.visibleArea(
            window: window, scroll: scroll, pinnedBottom: top, tabBar: tabs
        ) else { return nil }
        var bottom = visible.maxY
        if let save, save.intersects(visible) { bottom = min(bottom, save.minY) }
        let height = bottom - visible.minY - 12
        guard height > 44, visible.width > 24 else { return nil }
        return CGRect(x: visible.minX, y: visible.minY + 4, width: visible.width, height: height)
    }

    @MainActor
    func surface(in app: XCUIApplication) -> XCUIElement? {
        switch self {
        case .club: return app.scrollViews["shell.tab.club"]
        case .detail: return app.scrollViews["movieNight.detail.scroll"]
        case .edit: return app.scrollViews["movieNight.edit.form"]
        case .poll:
            let scroll = app.scrollViews["movieNight.filmPoll.create"]
            if scroll.exists { return scroll }
            return app.scrollViews.containing(.button, identifier: "movieNight.filmPoll.create.confirmTarget").firstMatch
        case .picker:
            // Either adjacent row identifies this List even if the other
            // scrolls out of the accessibility tree.
            let row = NSPredicate(format: "identifier == %@ OR label == %@",
                                  "movieNight.selection.filters", "Film entfernen / ohne Film")
            for lists in [app.collectionViews, app.tables, app.scrollViews] {
                let list = lists.containing(row).firstMatch
                if list.exists { return list }
            }
            return nil
        }
    }
}

extension MovieNightCompletionUITestCase {
    @MainActor
    func openNarrowNight(in app: XCUIApplication) {
        let next = app.buttons["shell.club.next-night"]
        revealNightAction(next, on: .club, in: app)
        next.tap()
        XCTAssertTrue(app.navigationBars["Filmabend"].waitForExistence(timeout: 5))
    }

    @MainActor
    func revealNightAction(_ button: XCUIElement, on route: MovieNightViewport, in app: XCUIApplication,
                           file: StaticString = #filePath, line: UInt = #line) {
        let bar = app.navigationBars[route.rawValue]
        XCTAssertTrue(bar.waitForExistence(timeout: 5), file: file, line: line)
        if route == .picker {
            XCTAssertTrue(app.buttons["movieNight.selection.filters"].waitForExistence(timeout: 5),
                          file: file, line: line)
        }
        guard let scroll = route.surface(in: app) else {
            viewportEvidence("PR02-FIX04-Auswahl", in: app)
            XCTFail("Keine Liste für die Filmauswahl.", file: file, line: line)
            return
        }
        XCTAssertTrue(scroll.waitForExistence(timeout: 5), file: file, line: line)
        let header = app.descendants(matching: .any).matching(identifier: "shell.header").firstMatch
        let hasFooter = route == .edit || route == .poll
        let saveID = route == .poll ? "movieNight.filmPoll.create.publish" : "movieNight.edit.save"
        let save = app.buttons[saveID]
        let window = app.windows.firstMatch
        let tabs = app.tabBars.firstMatch
        var motion = NightActionScroll(onClub: route == .club)
        var form = MovieNightFormGesture()
        let limit = 40
        for attempt in 0..<(limit + 1) {
            guard bar.exists, scroll.exists else {
                viewportEvidence("PR02-FIX04-Ansicht", in: app)
                XCTFail("Filmabendansicht gewechselt · \(route.rawValue)", file: file, line: line)
                return
            }
            guard !hasFooter || save.exists else {
                if route == .poll {
                    // Report exact lookup counts in the shared log. Never substitute
                    // a text match for the required button or expose the hierarchy.
                    let elements = app.descendants(matching: .any).matching(identifier: saveID).count
                    let label = NSPredicate(format: "label == %@", "Filmabstimmung veröffentlichen")
                    let labels = app.buttons.matching(label).count
                    let inherited = app.buttons.matching(identifier: "movieNight.filmPoll.create").count
                    print("TMC-PR10-FIX01 · Publish-ID \(elements) · Buttontext \(labels) · Formular-ID an Buttons \(inherited)")
                }
                viewportEvidence("PR10-FIX01-Fussleiste", in: app)
                XCTFail("Feste Aktion fehlt · \(route.rawValue) · \(saveID)", file: file, line: line)
                return
            }
            let bounds = window.frame
            let top = max(bar.frame.maxY, header.exists ? header.frame.maxY : bounds.minY)
            guard let area = MovieNightViewport.area(window: bounds, scroll: scroll.frame, top: top,
                                                    tabs: tabs.exists ? tabs.frame : nil,
                                                    save: hasFooter ? save.frame : nil) else {
                viewportEvidence("PR02-FIX04-Bereich", in: app)
                XCTFail("Kein bedienbarer Bereich · \(route.rawValue) · \(scroll.frame) · \(top)",
                        file: file, line: line)
                return
            }
            let target = button.exists ? button.frame : .zero
            let center = CGPoint(x: target.midX, y: target.midY)
            if !target.isEmpty, area.contains(center), button.isHittable {
                print("TMC-FIX04 \(route.rawValue) · bedienbar nach \(attempt) Gesten · \(target)")
                return
            }
            guard attempt < limit else {
                viewportEvidence("PR02-FIX04-Aktion", in: app)
                XCTFail("Filmabendaktion nicht bedienbar · \(route.rawValue) · Ziel \(target) · Bereich \(area)",
                        file: file, line: line)
                return
            }
            let offset = target.isEmpty ? area.height : target.midY - area.midY
            let proposed = motion.next(offset: offset, height: area.height, width: area.width)
            let step = hasFooter ? form.adjust(proposed, in: area, target: target) : proposed
            let origin = window.coordinate(withNormalizedOffset: .zero)
            let x = area.minX - bounds.minX + step.x
            let y = area.midY - bounds.minY
            let start = origin.withOffset(CGVector(dx: x, dy: y + step.travel / 2))
            let end = origin.withOffset(CGVector(dx: x, dy: y - step.travel / 2))
            print("TMC-FIX04 \(route.rawValue) · Ziel \(target) · Bereich \(area) · x \(x) · Weg \(step.travel)")
            start.press(forDuration: 0.1, thenDragTo: end, withVelocity: .slow, thenHoldForDuration: 0.30)
        }
    }

    @MainActor
    func checkNightFooter(_ action: XCUIElement, in app: XCUIApplication,
                          file: StaticString = #filePath, line: UInt = #line) {
        guard action.wait(for: \.isHittable, toEqual: true, timeout: 5) else {
            viewportEvidence("PR02-FIX04-Fussleiste", in: app)
            XCTFail("Feste Filmabendaktion nicht bedienbar.", file: file, line: line)
            return
        }
        let frame = action.frame
        XCTAssertTrue(app.windows.firstMatch.frame.insetBy(dx: -1, dy: -1).contains(frame), file: file, line: line)
        XCTAssertGreaterThanOrEqual(frame.height, 44, file: file, line: line)
        let keyboard = app.keyboards.firstMatch
        if keyboard.exists {
            XCTAssertFalse(frame.insetBy(dx: 1, dy: 1).intersects(keyboard.frame), file: file, line: line)
        }
    }
}
