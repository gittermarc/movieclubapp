import XCTest
import UIKit

/// Geometry assertions complement actual taps: a partially covered element
/// can exist, and can even be hittable, without being completely visible.
class AppShellLayoutUITestCase: AppShellUITestCase {
    @MainActor
    @discardableResult
    func assertContext(in app: XCUIApplication,
                       file: StaticString = #filePath, line: UInt = #line) -> XCUIElement {
        let headers = app.descendants(matching: .any).matching(identifier: "shell.header")
        let header = headers.firstMatch
        XCTAssertTrue(header.waitForExistence(timeout: 8), file: file, line: line)
        XCTAssertEqual(headers.count, 1, file: file, line: line)
        let window = app.windows.firstMatch.frame.insetBy(dx: -1, dy: -1)
        XCTAssertTrue(window.contains(header.frame), file: file, line: line)
        for name in ["group", "member", "activity"] {
            let control = app.buttons["content.context.\(name)"]
            XCTAssertTrue(control.exists && control.isHittable, name, file: file, line: line)
            XCTAssertGreaterThanOrEqual(control.frame.width, 44, file: file, line: line)
            XCTAssertGreaterThanOrEqual(control.frame.height, 44, file: file, line: line)
            XCTAssertTrue(header.frame.insetBy(dx: -1, dy: -1).contains(control.frame), name, file: file, line: line)
        }
        let centerX = header.frame.midX
        let bars = app.navigationBars.allElementsBoundByIndex.filter {
            $0.frame.minX <= centerX && $0.frame.maxX >= centerX
        }
        if let bar = bars.last {
            XCTAssertGreaterThanOrEqual(header.frame.minY + 2, bar.frame.maxY, file: file, line: line)
        } else {
            XCTFail("Der Kontext benötigt eine zuständige native Navigationsleiste.", file: file, line: line)
        }
        return header
    }

    @MainActor
    func assertBelowContext(_ element: XCUIElement, in app: XCUIApplication,
                            requireVisible: Bool = true,
                            file: StaticString = #filePath, line: UInt = #line) {
        let header = assertContext(in: app, file: file, line: line)
        XCTAssertTrue(element.waitForExistence(timeout: 5), file: file, line: line)
        XCTAssertGreaterThanOrEqual(element.frame.minY + 1, header.frame.maxY, file: file, line: line)
        XCTAssertFalse(element.frame.intersects(header.frame.insetBy(dx: 1, dy: 1)), file: file, line: line)
        if requireVisible {
            XCTAssertTrue(element.isHittable, file: file, line: line)
            XCTAssertTrue(app.windows.firstMatch.frame.insetBy(dx: -1, dy: -1).contains(element.frame), file: file, line: line)
            if app.tabBars.firstMatch.exists, app.tabBars.firstMatch.isHittable,
               !app.tabBars.firstMatch.frame.isEmpty {
                XCTAssertLessThanOrEqual(element.frame.maxY, app.tabBars.firstMatch.frame.minY + 1, file: file, line: line)
            }
        }
    }

    @MainActor
    func element(_ identifier: String, in app: XCUIApplication) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: identifier).firstMatch
    }
}
