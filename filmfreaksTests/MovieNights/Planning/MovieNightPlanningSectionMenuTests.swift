import Foundation
import UIKit
internal import SwiftUI
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightPlanningSectionMenuTests {
    @Test func onlyShortHostsWithContextAndAccessibilityTextShareTheContextRow() {
        typealias Placement = MovieNightPlanningSectionPlacement
        for size in [DynamicTypeSize.accessibility1, .accessibility2, .accessibility3,
                     .accessibility4, .accessibility5] {
            let short = Placement(heightClass: .compact, textSize: size, hasContext: true)
            let sheet = Placement(heightClass: .compact, textSize: size, hasContext: false)
            let tall = Placement(heightClass: .regular, textSize: size, hasContext: true)
            let unknown = Placement(heightClass: nil, textSize: size, hasContext: true)
            #expect(short == .besideContext)
            #expect(sheet == .inset)
            #expect(tall == .inset)
            #expect(unknown == .inset)
        }
        for size in [DynamicTypeSize.large, .xxxLarge] {
            let short = Placement(heightClass: .compact, textSize: size, hasContext: true)
            #expect(short == .inset)
        }
    }

    @Test func contextMenuKeepsAFullTargetForEverySection() {
        for section in MovieNightPlanningSection.allCases {
            let menu = MovieNightPlanningSectionMenu(selection: .constant(section), iconOnly: true)
                .buttonStyle(.plain)
                .fixedSize()
                .environment(\.locale, Locale(identifier: "de_DE"))
                .environment(\.verticalSizeClass, .compact)
                .environment(\.dynamicTypeSize, .accessibility5)
            let host = UIHostingController(rootView: menu)
            let size = host.sizeThatFits(in: CGSize(width: 100, height: 100))
            #expect(size.width.isFinite && size.width >= 44)
            #expect(size.height.isFinite && size.height >= 44)
            #expect(size.width >= 52 && size.height >= 52)
        }
    }

    @Test func recordedMenuFramesExplainBothFailuresAndTheSharedHeight() {
        // Use the two recorded iPhone 17 Pro frames independently of SwiftUI.
        let headerStart: CGFloat = 112
        let headerEnd: CGFloat = 248
        let insetEnd: CGFloat = 324 + 2.0 / 3.0
        let toolbarMenu = CGRect(x: 98, y: 60, width: 45 + 1.0 / 3.0, height: 36)
        let tabStart: CGFloat = 338
        let placement = MovieNightPlanningSectionPlacement(
            heightClass: .compact, textSize: .accessibility5, hasContext: true
        )
        let center = (headerStart + headerEnd) / 2
        let end = placement == .besideContext ? center + 26 : insetEnd
        let available = tabStart - max(headerEnd, end)
        #expect(tabStart - insetEnd < 44)
        #expect(toolbarMenu.width >= 44)
        #expect(toolbarMenu.height < 44)
        #expect(end <= headerEnd)
        #expect(available == 90)
        #expect(available > 44)
    }
}
