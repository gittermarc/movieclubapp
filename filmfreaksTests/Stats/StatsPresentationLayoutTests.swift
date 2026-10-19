import Foundation
import UIKit
internal import SwiftUI
import Testing
@testable import filmfreaks

@MainActor
struct StatsPresentationLayoutTests {
    @Test(arguments: [CGFloat(280), 340, 540, 900], [false, true])
    func summaryHasNaturalHeightAtNarrowWidthsAndAccessibilityText(width: CGFloat, dark: Bool) throws {
        let resources = DataSafetyResources(component: "stats-summary-layout")
        defer { try? resources.dispose() }
        let settings = DisplaySettings(defaults: resources.defaults)
        let snapshot = StatsIncrementalTestSupport.build(
            StatsIncrementalTestSupport.inputs(context: StatsIncrementalTestSupport.context()))
        let normal = size(summary: snapshot, width: width, settings: settings, dark: dark, text: .large)
        let large = size(summary: snapshot, width: width, settings: settings, dark: dark, text: .accessibility5)
        #expect(normal.width <= width + 1 && normal.height > 100)
        #expect(large.width <= width + 1 && large.height > normal.height)
        #expect(large.height.isFinite && normal.height.isFinite)
    }

    @Test func longSectionPreviewsAndPeriodLabelsWrapInsteadOfKeepingAOneLineHeight() throws {
        let resources = DataSafetyResources(component: "stats-section-layout")
        defer { try? resources.dispose() }
        let settings = DisplaySettings(defaults: resources.defaults)
        let header = StatsSectionHeaderView(section: .filmYear, isExpanded: false, onToggle: {})
            .environmentObject(settings)
            .environment(\.dynamicTypeSize, .accessibility5)
        let narrowHeader = UIHostingController(rootView: header).sizeThatFits(in: CGSize(width: 280, height: 10_000))
        #expect(narrowHeader.width <= 281 && narrowHeader.height > 100)
        let periods = StatsWrappingLayout(spacing: 8) {
            ForEach(StatsTimeRange.allCases) { range in
                Text(range.rawValue).font(.body).padding(8).frame(minHeight: 44)
            }
        }
        .environment(\.dynamicTypeSize, .accessibility5)
        let narrow = UIHostingController(rootView: periods).sizeThatFits(in: CGSize(width: 280, height: 10_000))
        let wide = UIHostingController(rootView: periods).sizeThatFits(in: CGSize(width: 900, height: 10_000))
        #expect(narrow.width <= 281 && narrow.height > wide.height)
    }

    private func size(summary: StatsSnapshot, width: CGFloat, settings: DisplaySettings,
                      dark: Bool, text: DynamicTypeSize) -> CGSize {
        let content = StatsOverviewSummaryView(snapshot: summary, ratingDisplayMode: .fazitAverage,
            mostRecentDateText: "19. Oktober 2026")
            .environmentObject(settings)
            .environment(\.dynamicTypeSize, text)
            .environment(\.colorScheme, dark ? .dark : .light)
        return UIHostingController(rootView: content).sizeThatFits(in: CGSize(width: width, height: 10_000))
    }
}
