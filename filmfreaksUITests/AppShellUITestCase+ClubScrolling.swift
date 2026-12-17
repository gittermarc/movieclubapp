import CoreGraphics
import XCTest

extension AppShellUITestCase {
    @MainActor
    func revealClubTarget(_ element: XCUIElement, in app: XCUIApplication,
                          owner: ClubScrollViewport.Owner, attempts: Int) {
        let window = app.windows.firstMatch
        let surface: XCUIElement
        switch owner {
        case .home: surface = app.scrollViews["shell.tab.club"]
        case .drafts: surface = app.scrollViews["shell.club.drafts.list"]
        case .editor:
            let form = app.scrollViews.containing(.textView, identifier: "rating.editor.comment").firstMatch
            surface = form.exists ? form : window
        case .completion:
            surface = app.scrollViews["movieNight.completion.form"]
        }

        var viewport = ClubScrollViewport()
        var lastArea = CGRect.zero
        for attempt in 0..<(attempts + 1) {
            guard window.exists, surface.exists else {
                viewportEvidence("PR02-FIX13-Scrollwechsel", in: app)
                XCTFail("Scrollansicht vor dem Ziel geschlossen · \(owner.rawValue)")
                return
            }
            let bounds = window.frame
            guard let area = clubArea(in: app, owner: owner, window: bounds, scroll: surface.frame) else {
                viewportEvidence("PR02-FIX13-Scrollbereich", in: app)
                XCTFail("Keine freie Scrollfläche · \(owner.rawValue) · Fenster \(bounds) · Inhalt \(surface.frame)")
                return
            }
            lastArea = area
            let target = element.exists ? element.frame : .zero
            if owner == .editor, let exposed = ClubScrollViewport.exposedEditorComment(target, in: area),
               element.elementType == .textView, element.identifier == "rating.editor.comment" {
                let hittable = element.isHittable
                print("TMC-PR02-FIX13 Kommentar nach \(attempt) Gesten · Ausschnitt \(exposed) · bedienbar \(hittable)")
                if hittable { return }
            }
            if !target.isEmpty, area.contains(CGPoint(x: target.midX, y: target.midY)),
               element.isHittable {
                print("TMC-PR02-FIX13 \(owner.rawValue) nach \(attempt) Gesten bedienbar · \(target)")
                return
            }
            guard attempt < attempts else { break }
            let step = viewport.next(in: area, target: target, owner: owner)
            let origin = window.coordinate(withNormalizedOffset: .zero)
            let start = origin.withOffset(CGVector(dx: step.start.x - bounds.minX, dy: step.start.y - bounds.minY))
            let end = origin.withOffset(CGVector(dx: step.end.x - bounds.minX, dy: step.end.y - bounds.minY))
            print("TMC-PR02-FIX13 \(owner.rawValue) Geste \(attempt + 1) · Fläche \(area) "
                  + "· Ziel \(target) · von \(step.start) bis \(step.end) · Schwung \(step.fast)")
            start.press(forDuration: 0.1, thenDragTo: end, withVelocity: step.fast ? .fast : .slow,
                        thenHoldForDuration: step.fast ? 0 : 0.30)
        }
        viewportEvidence("PR02-FIX13-Scrollziel", in: app)
        XCTAssertTrue(element.exists, "Ziel nach dem Scrollen nicht vorhanden. \(element)")
        XCTAssertTrue(element.isHittable, "Ziel nicht bedienbar. \(element) im Bereich \(lastArea)")
    }

    @MainActor
    private func clubArea(in app: XCUIApplication, owner: ClubScrollViewport.Owner,
                          window: CGRect, scroll: CGRect) -> CGRect? {
        let bar: XCUIElement
        switch owner {
        case .editor: bar = app.navigationBars["Bewertungen"]
        case .completion: bar = app.navigationBars["Filmabend"]
        case .home, .drafts: bar = app.navigationBars.firstMatch
        }
        var top = bar.exists ? bar.frame.maxY : window.minY
        var footer: CGRect?
        var tabs: CGRect?
        switch owner {
        case .editor:
            let picker = app.segmentedControls.firstMatch
            if picker.exists { top = max(top, picker.frame.maxY) }
            let status = app.staticTexts.matching(NSPredicate(
                format: "identifier == %@ OR identifier == %@ OR label == %@",
                "rating.editor.error", "rating.flow.feedback", "Entwurf noch nicht abgegeben"
            )).firstMatch
            let progress = app.staticTexts["rating.continuation.remaining"]
            let save = app.buttons["rating.editor.save"]
            footer = ClubScrollViewport.editorFooter(status: status.exists ? status.frame : nil,
                                                     progress: progress.exists ? progress.frame : nil,
                                                     save: save.exists ? save.frame : nil)
        case .completion:
            // The calendar presents its own Filmabend. XCTest can still list
            // the shell's context and tab bar behind that presentation.
            let confirm = app.buttons["movieNight.completion.confirm"]
            if confirm.exists { footer = confirm.frame }
        case .home, .drafts:
            let header = app.descendants(matching: .any).matching(identifier: "shell.header").firstMatch
            if header.exists { top = max(top, header.frame.maxY) }
            let tabBar = app.tabBars.firstMatch
            if tabBar.exists { tabs = tabBar.frame }
        }
        let keyboard = app.keyboards.firstMatch
        return ClubScrollViewport.area(window: window, scroll: scroll, top: top, tabs: tabs,
                                       keyboard: keyboard.exists ? keyboard.frame : nil, footer: footer)
    }
}
