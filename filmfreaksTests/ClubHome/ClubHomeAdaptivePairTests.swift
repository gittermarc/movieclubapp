import Foundation
internal import SwiftUI
import UIKit
import Testing
@testable import filmfreaks

@MainActor
struct ClubHomeAdaptivePairTests {
    @Test func realLayoutSwitchesAtTheBoundaryAndNeverStretchesTheShorterCard() {
        let pair = ClubHomeAdaptivePair(leadingMinimumWidth: 380, trailingMinimumWidth: 320, spacing: 20) {
            Color.clear.frame(height: 83)
        } trailing: {
            Color.clear.frame(height: 217)
        }
        #expect(abs(height(pair, width: 719) - 320) < 1)
        #expect(abs(height(pair, width: 720) - 217) < 1)
        #expect(abs(height(pair, width: 1_040) - 217) < 1)
        #expect(abs(height(pair, width: 1_040, textSize: .accessibility3) - 320) < 1)
    }

    @Test func absentOptionalContentUsesTheWholeWidthWithoutAPlaceholderOrGap() {
        let text = Text(String(repeating: "Ein vollständiger, gut lesbarer Clubhinweis. ", count: 8))
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
        let absentRight = ClubHomeAdaptivePair(leadingMinimumWidth: 380, trailingMinimumWidth: 320, spacing: 20) {
            text
        } trailing: { EmptyView() }
        let absentLeft = ClubHomeAdaptivePair(leadingMinimumWidth: 380, trailingMinimumWidth: 320, spacing: 20) {
            EmptyView()
        } trailing: { text }
        for width in [CGFloat(300), 720, 1_040] {
            let expected = height(text, width: width)
            #expect(abs(height(absentRight, width: width) - expected) < 1)
            #expect(abs(height(absentLeft, width: width) - expected) < 1)
        }
    }

    @Test func fullTextUsesItsNaturalHeightInBothDirectionsAndAtLargeType() {
        let text = Text(String(repeating: "Ein langer Titel und ein vollständiger Termin mit Uhrzeit. ", count: 12))
            .fixedSize(horizontal: false, vertical: true)
        let pair = ClubHomeAdaptivePair(leadingMinimumWidth: 380, trailingMinimumWidth: 320, spacing: 20) {
            text
        } trailing: { text }
        let normal = height(pair, width: 1_040)
        #expect(normal > 0 && normal.isFinite)
        #expect(height(pair, width: 300) > normal)
        #expect(height(pair, width: 1_040, textSize: .accessibility3) > normal)
        #expect(abs(height(pair.environment(\.layoutDirection, .rightToLeft), width: 1_040) - normal) < 1)
    }

    private func height<V: View>(_ view: V, width: CGFloat, textSize: DynamicTypeSize = .large) -> CGFloat {
        let host = UIHostingController(rootView: view.environment(\.dynamicTypeSize, textSize))
        return host.sizeThatFits(in: CGSize(width: width, height: 30_000)).height
    }
}
