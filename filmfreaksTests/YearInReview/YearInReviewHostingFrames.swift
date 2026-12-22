#if DEBUG && targetEnvironment(simulator)
internal import CoreGraphics
import Foundation
import Testing
import UIKit
@testable import filmfreaks

@MainActor
final class YearInReviewHostingFrames {
    typealias Part = YearInReviewLayoutPart
    private var mounted: [Part: [UUID: CGRect]] = [:]
    private(set) var latest: [Part: CGRect] = [:]

    func record(_ part: Part, instance: UUID, frame: CGRect?) {
        mounted[part, default: [:]][instance] = frame
        latest[part] = mounted[part]?.values.first
    }

    private func verifyRoles(_ expected: Set<Part>, label: String) {
        #expect(Set(latest.keys) == expected, "\(label) · unerwartete Inhalte")
        let duplicates = mounted.filter { $0.value.count > 1 }.map { $0.key }
        #expect(duplicates.isEmpty, "\(label) · mehrfach montierte Rollen \(duplicates)")
    }

    func verify(_ label: String, root: UIView, viewport: CGSize, actions: [Part], texts: [Part],
                initiallyVisible: [Part]) async throws {
        let parts = actions + texts
        let expected = Set(parts + [.page, .viewport])
        var previous: [Part: CGRect] = [:]
        do {
            try await dataSafetyEventually("\(label) · stabile Geometrie") {
                root.setNeedsLayout()
                root.layoutIfNeeded()
                defer { previous = self.latest }
                return previous == self.latest && expected.allSatisfy { self.latest[$0]?.isEmpty == false }
            }
            #expect(parts.count + 2 == expected.count, "\(label) · doppelte Sollrolle")
            verifyRoles(expected, label: label)
            let bounds = try #require(latest[.viewport])
            let page = try #require(latest[.page])
            let outer = Self.container(in: root)
            let scroll = try #require(outer)
            #expect(abs(bounds.width - viewport.width) <= 1 && abs(bounds.height - viewport.height) <= 1, "\(label)")
            #expect(abs(scroll.bounds.width - bounds.width) <= 1, "\(label)")
            #expect(abs(scroll.bounds.height - bounds.height) <= 1, "\(label)")
            #expect(scroll.contentSize.width <= bounds.width + 1, "\(label)")
            #expect(page.minX >= bounds.minX - 1 && page.maxX <= bounds.maxX + 1, "\(label)")
            #expect(scroll.contentSize.height >= page.height - 1, "\(label)")
            try checkSiblings(label, page: page, parts: parts, actions: Set(actions))
            try checkFilmRows(label, texts: texts)
            if texts.contains(.storyScene(.credits)) { try checkCreditRows(label, texts: texts) }
            if actions.contains(.storyReveal) {
                if texts.contains(.storyScene(.memory)) {
                    try checkGrades(label)
                } else {
                    try checkChoices(label)
                }
            }
            if texts.contains(.storyResult(0)) { try checkArticles(label, texts: texts) }
            if actions.contains(.storyLoad) {
                let notice = try #require(latest[.storyLoadHelp])
                let button = try #require(latest[.storyLoad])
                #expect(notice.maxY <= button.minY + 1, "\(label) · Hinweis erst nach der Ladeaktion")
            }
            // The v1 measurement reads these fields without scrolling first.
            for part in initiallyVisible {
                let frame = try #require(latest[part])
                #expect(bounds.insetBy(dx: -1, dy: -1).contains(frame),
                        "\(label) · \(part) vor dem Scrollen nicht vollständig sichtbar")
            }
            let ordered = parts.sorted { (latest[$0]?.minY ?? 0) < (latest[$1]?.minY ?? 0) }
            let reader = YearInReviewHostingScroll(root: root, scroll: scroll, viewport: bounds)
            try await reader.reveal(.page, edge: .top, frames: self, label: label)
            for part in ordered {
                let frame = try #require(latest[part])
                if frame.height > bounds.height {
                    #expect(!actions.contains(part), "\(label) · Taste höher als der sichtbare Bereich")
                    try await reader.reveal(part, edge: .top, frames: self, label: label)
                    try await reader.reveal(part, edge: .bottom, frames: self, label: label)
                } else {
                    try await reader.reveal(part, edge: .whole, frames: self, label: label)
                }
            }
            try await reader.reveal(.page, edge: .bottom, frames: self, label: label)
            verifyRoles(expected, label: label)
        } catch {
            let missing = expected.subtracting(latest.keys)
            Issue.record("\(label) · fehlend \(missing) · letzte Geometrie \(latest)")
            throw error
        }
    }

    /// Keep the visible reading order of the separately labelled film rows
    /// consistent with the chronological sequence announced by the calendar.
    private func checkFilmRows(_ label: String, texts: [Part]) throws {
        guard texts.contains(.storyScene(.calendar)) else { return }
        var previous = try #require(latest[.storyScene(.calendar)])
        var position = 0
        for part in texts {
            guard case .storyFilm(let index) = part else { continue }
            let frame = try #require(latest[part])
            #expect(index == position && frame.minY >= previous.maxY - 1,
                    "\(label) · Lesereihenfolge bei Filmtitel \(index)")
            previous = frame
            position += 1
        }
        #expect(position > 0 && position <= 3, "\(label) · Titel je Seite")
    }

    private func checkSiblings(_ label: String, page: CGRect, parts: [Part], actions: Set<Part>) throws {
        let content = page.insetBy(dx: -1, dy: -1)
        for (index, part) in parts.enumerated() {
            let frame = try #require(latest[part])
            #expect(content.contains(frame), "\(label) · \(part) außerhalb der Seite")
            if actions.contains(part) {
                #expect(frame.width >= 44 && frame.height >= 44, "\(label) · \(part) kleiner als 44 × 44 pt")
            }
            if part == .image {
                #expect(abs(frame.height * 0.8 - frame.width) <= 1, "\(label) · Seitenverhältnis der Karte")
            }
            for other in parts.prefix(index) {
                let sibling = try #require(latest[other])
                let overlap = sibling.intersection(frame)
                #expect(overlap.isEmpty || overlap.width <= 1 || overlap.height <= 1,
                        "\(label) · \(part) überdeckt \(other)")
            }
        }
    }

    private static func container(in root: UIView) -> UIScrollView? {
        guard !root.isHidden else { return nil }
        if let scroll = root as? UIScrollView, !scroll.bounds.isEmpty { return scroll }
        for child in root.subviews {
            if let scroll = container(in: child) { return scroll }
        }
        return nil
    }
}
#endif
