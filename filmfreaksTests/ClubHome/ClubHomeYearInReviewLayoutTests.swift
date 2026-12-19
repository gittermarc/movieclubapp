#if targetEnvironment(simulator)
import Foundation
import UIKit
internal import SwiftUI
import Testing
@testable import filmfreaks

@MainActor
struct ClubHomeYearInReviewLayoutTests {
    @Test(arguments: [CGFloat(280), 320, 768, 1_024])
    func entryAndExplanationsGrowWithTextWithinTheProposedWidth(width: CGFloat) throws {
        let runtime = DataSafetyRuntime.currentSnapshot
        try #require(runtime.launchDecision.mode == .testing)
        try #require(runtime.requiresIsolation && !runtime.allowsLiveServices)
        for scenario in ["full", "undated", "members-unavailable", "unavailable"] {
            let snapshot = ClubHomeDashboardTestData.snapshot(scenario)
            let available = snapshot.sourceState.canOpenYearInReview(in: snapshot.context)
            #expect(available == (scenario == "full" || scenario == "undated"))
            for dark in [false, true] {
                for adapted in [false, true] {
                    let normal = measure(snapshot, width: width, text: .large, dark: dark, adapted: adapted)
                    let large = measure(snapshot, width: width, text: .accessibility5, dark: dark, adapted: adapted)
                    #expect(normal.width > 0 && normal.width <= width + 1)
                    #expect(large.width > 0 && large.width <= width + 1)
                    #expect(normal.height.isFinite && normal.height > 100)
                    #expect(large.height.isFinite && large.height > normal.height)
                }
            }
        }
    }

    private func measure(
        _ snapshot: ClubHomeSnapshot, width: CGFloat, text: DynamicTypeSize, dark: Bool, adapted: Bool
    ) -> CGSize {
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = Locale(identifier: "de_DE")
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let content = ClubHomeProgressView(snapshot: snapshot)
            .environmentObject(DisplaySettings.transient())
            .environment(\.locale, Locale(identifier: "de_DE"))
            .environment(\.calendar, calendar)
            .environment(\.timeZone, calendar.timeZone)
            .environment(\.dynamicTypeSize, text)
            .environment(\.displayScale, 2)
            .environment(\.colorScheme, dark ? .dark : .light)
            .environment(\.movieDetailAccessibilityOverride, MovieDetailAccessibilitySettings(
                reduceMotion: adapted, reduceTransparency: adapted, increasedContrast: adapted
            ))
        return UIHostingController(rootView: content).sizeThatFits(in: CGSize(width: width, height: 50_000))
    }
}
#endif
