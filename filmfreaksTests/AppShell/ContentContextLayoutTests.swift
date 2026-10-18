import Foundation
internal import SwiftUI
import UIKit
import Testing
@testable import filmfreaks

@MainActor
struct ContentContextLayoutTests {
    @Test func realLayoutAllocatesFullRowsAtBothNarrowBoundaries() {
        #expect(abs(height(width: 240) - 44) < 1)
        #expect(abs(height(width: 239) - 94) < 1)
        #expect(abs(height(width: 138) - 94) < 1)
        #expect(abs(height(width: 137) - 144) < 1)
    }

    @Test func removingTheOptionalActivityReclaimsItsWidthAndGap() {
        #expect(abs(height(width: 190, activity: false) - 44) < 1)
        #expect(abs(height(width: 189, activity: false) - 94) < 1)
        #expect(abs(height(width: 240, accessibility: true) - 94) < 1)
    }

    @Test func longNamesAndAccessibilityUseNaturalHeightsInEitherDirection() {
        let view = ContentContextLayout(groupMinimum: 96, memberMinimum: 88, spacing: 6,
                                        usesAccessibilityText: true) {
            Text(String(repeating: "Ein sehr langer Gruppenname ", count: 4))
                .fixedSize(horizontal: false, vertical: true)
            Text(String(repeating: "Ein vollständiger Profilname ", count: 4))
                .fixedSize(horizontal: false, vertical: true)
            Color.clear.frame(width: 44, height: 44)
        }
        let host = UIHostingController(rootView: view.environment(\.dynamicTypeSize, .accessibility3))
        let size = host.sizeThatFits(in: CGSize(width: 280, height: 30_000))
        #expect(size.width <= 281)
        #expect(size.height.isFinite && size.height > 144)
        #expect(abs(height(width: 240, direction: .rightToLeft) - height(width: 240)) < 1)
    }

    @Test func insetWithoutAShellOrWithADisabledHostDoesNotReserveAHeader() {
        let absent = UIHostingController(rootView: Color.clear.frame(height: 75).appShellContextInset())
        let disabled = UIHostingController(rootView: Color.clear.frame(height: 75)
            .appShellContextInset(isEnabled: false)
            .environment(\.appShellContextAction, AppShellContextAction(perform: { _ in })))
        for height in [absent.sizeThatFits(in: CGSize(width: 320, height: 1_000)).height,
                       disabled.sizeThatFits(in: CGSize(width: 320, height: 1_000)).height] {
            #expect(abs(height - 75) < 1)
        }
    }

    private func height(width: CGFloat, activity: Bool = true, accessibility: Bool = false,
                        direction: LayoutDirection = .leftToRight) -> CGFloat {
        let host = UIHostingController(rootView: ContentContextLayout(
            groupMinimum: 96, memberMinimum: 88, spacing: 6,
            usesAccessibilityText: accessibility, layoutDirection: direction
        ) {
            Color.clear.frame(height: 44)
            Color.clear.frame(height: 44)
            if activity { Color.clear.frame(width: 44, height: 44) }
        })
        return host.sizeThatFits(in: CGSize(width: width, height: 30_000)).height
    }
}
