#if DEBUG && targetEnvironment(simulator)
internal import CoreGraphics
import Foundation
import Testing
import UIKit
@testable import filmfreaks

/// This sink only receives fixed roles and rectangles. It publishes no layout state to SwiftUI.
@MainActor
final class CollectionExportHostingFrames {
    var latest: [String: CGRect] = [:]

    func verify(_ label: String, root: UIView, viewport: CGSize, actions: [String], texts: [String]) async throws {
        let ordered = texts + actions
        let expected = Set(ordered + ["page", "viewport"])
        var previous: [String: CGRect] = [:]
        do {
            try await dataSafetyEventually("\(label) · stabile Geometrie") {
                root.setNeedsLayout()
                root.layoutIfNeeded()
                defer { previous = self.latest }
                return previous == self.latest && expected.allSatisfy { self.latest[$0]?.isEmpty == false }
            }
        } catch {
            Issue.record("\(label) · fehlende Rollen \(expected.subtracting(latest.keys).sorted())")
            throw error
        }
        #expect(Set(latest.keys) == expected, "\(label) · unerwartete Inhalte")
        let bounds = try #require(latest["viewport"])
        let page = try #require(latest["page"])
        let container = Self.container(in: root)
        let scroll = try #require(container)
        #expect(abs(bounds.width - viewport.width) <= 1 && abs(bounds.height - viewport.height) <= 1, "\(label)")
        #expect(abs(scroll.bounds.width - bounds.width) <= 1, "\(label)")
        #expect(abs(scroll.bounds.height - bounds.height) <= 1, "\(label)")
        #expect(scroll.contentSize.width <= bounds.width + 1, "\(label)")
        #expect(scroll.contentSize.height >= page.height - 1, "\(label)")
        #expect(page.minX >= bounds.minX - 1 && page.maxX <= bounds.maxX + 1, "\(label)")

        try checkSiblings(label, page: page, parts: ordered, actions: Set(actions))
        let reader = CollectionExportHostingScroll(root: root, scroll: scroll, viewport: bounds)
        try await reader.reveal("page", edge: .top, frames: self, label: label)
        for role in ordered {
            let frame = try #require(latest[role])
            if frame.height > bounds.height {
                #expect(!actions.contains(role), "\(label) · \(role) höher als der sichtbare Bereich")
                try await reader.reveal(role, edge: .top, frames: self, label: label)
                try await reader.reveal(role, edge: .bottom, frames: self, label: label)
            } else {
                try await reader.reveal(role, edge: .whole, frames: self, label: label)
            }
        }
        try await reader.reveal("page", edge: .bottom, frames: self, label: label)
    }

    private func checkSiblings(_ label: String, page: CGRect, parts: [String], actions: Set<String>) throws {
        let content = page.insetBy(dx: -1, dy: -1)
        // The export has a single reading column. Check its visual order as well as overlap.
        var previousBottom = page.minY
        for role in parts {
            let frame = try #require(latest[role])
            #expect(content.contains(frame), "\(label) · \(role) außerhalb der Seite")
            if actions.contains(role) {
                #expect(frame.width >= 44 && frame.height >= 44, "\(label) · \(role) kleiner als 44 × 44 pt")
            }
            #expect(frame.minY >= previousBottom - 1, "\(label) · \(role) falsche Reihenfolge oder Überdeckung")
            previousBottom = frame.maxY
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
