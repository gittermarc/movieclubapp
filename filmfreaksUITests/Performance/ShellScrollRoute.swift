import CoreGraphics
import XCTest

/// Default "Gesehen" cards. Coordinates are fractions of the movie column,
/// not of the device screen. Hold before lifting to avoid momentum flings.
@MainActor
struct ShellScrollRoute {
    static let dragColumn: CGFloat = 0.44
    let firstMovie: XCUIElement
    let viewportSize: CGSize
    let top: XCUICoordinate
    let bottom: XCUICoordinate
    let legCount = 3

    init(in app: XCUIApplication) throws {
        let lists = app.descendants(matching: .any).matching(identifier: "content.movies.scroll")
        let movieID = "content.movie.open.40000000-0000-4000-8000-000000000001"
        let film = app.buttons.matching(identifier: movieID).firstMatch
        guard lists.firstMatch.waitForExistence(timeout: 30) else {
            throw ShellMeasurementError("Im Filme-Tab fehlt die Liste content.movies.scroll.")
        }
        guard film.waitForExistence(timeout: 60) else {
            throw ShellMeasurementError("Die erste erwartete Gesehen-Karte fehlt in der Liste.")
        }
        guard film.wait(for: \.isHittable, toEqual: true, timeout: 10) else {
            throw ShellMeasurementError("Die erste Gesehen-Karte ist nicht erreichbar.")
        }
        let window = app.windows.firstMatch
        let bounds = window.frame
        let area = try Self.visibleRows(in: app, window: bounds, lists: lists, movieID: movieID)
        firstMovie = film
        viewportSize = area.size
        // The first row can leave the accessibility tree after the first drag.
        // Resolve its column once and keep both coordinates fixed to the window.
        let origin = window.coordinate(withNormalizedOffset: .zero)
        let x = area.minX - bounds.minX + area.width * Self.dragColumn
        let y = area.minY - bounds.minY
        top = origin.withOffset(CGVector(dx: x, dy: y + area.height * 0.22))
        bottom = origin.withOffset(CGVector(dx: x, dy: y + area.height * 0.72))
    }

    var gestureCount: Int { legCount * 2 }

    /// Includes the UI automation, bounded gesture holds and position checks.
    /// The duration is a route time, not an estimate of dropped frames.
    func run() {
        XCTAssertTrue(firstMovie.exists && firstMovie.isHittable)
        let start = firstMovie.frame.minY
        drag(from: bottom, to: top)
        let stillVisible = firstMovie.exists && firstMovie.isHittable
        if stillVisible {
            // A short split window can still show part of the very tall first card.
            XCTAssertLessThan(firstMovie.frame.minY, start, "Die Filmliste hat sich nicht bewegt.")
        }
        drag(from: top, to: bottom)
        XCTAssertTrue(firstMovie.exists && firstMovie.isHittable, "Die erste Karte wurde nicht wieder erreicht.")
    }

    private func drag(from start: XCUICoordinate, to end: XCUICoordinate) {
        for _ in 0..<legCount {
            start.press(forDuration: 0.1, thenDragTo: end, withVelocity: .fast, thenHoldForDuration: 0.2)
        }
    }
}
