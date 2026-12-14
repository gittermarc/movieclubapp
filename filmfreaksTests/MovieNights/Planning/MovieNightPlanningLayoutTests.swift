import Foundation
import UIKit
internal import SwiftUI
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightPlanningLayoutTests {
    @Test(arguments: [CGFloat(280), 320, 402, 768])
    func accessibleSectionControlLeavesRoomForCalendar(width: CGFloat) {
        for section in MovieNightPlanningSection.allCases {
            checkSectionSize(section, width: width)
        }
    }

    private func checkSectionSize(_ section: MovieNightPlanningSection, width: CGFloat) {
        let view = MovieNightPlanningSectionPicker(selection: .constant(section))
            .padding(.horizontal, 16)
            .environmentObject(DisplaySettings.transient())
            .environment(\.locale, Locale(identifier: "de_DE"))
            .environment(\.dynamicTypeSize, .accessibility5)
        let host = UIHostingController(rootView: view)
        let size = host.sizeThatFits(in: CGSize(width: width, height: 1_000))
        #expect(size.width.isFinite && size.width > 0 && size.width <= width + 1)
        #expect(size.height.isFinite && size.height >= 44)
        // A 240 pt region below the context bar must retain more than 88 pt
        // for scrolling, even with 16 pt of outer padding at both edges.
        #expect(240 - 32 - size.height >= 88)
    }

    @Test(arguments: [CGFloat(320), 760])
    func compactHeightRetainsTheAccessibleMenuAndReducesOnlyItsMargins(width: CGFloat) {
        let settings = DisplaySettings.transient()
        for section in MovieNightPlanningSection.allCases {
            let menu = MovieNightPlanningSectionPicker(selection: .constant(section))
                .padding(.horizontal, 16)
            let bar = MovieNightPlanningSectionBar(selection: .constant(section))
            for heightClass in [UserInterfaceSizeClass.compact, .regular] {
                let content = measure(menu, width: width, heightClass: heightClass, settings: settings)
                let pinned = measure(bar, width: width, heightClass: heightClass, settings: settings)
                let margin: CGFloat = heightClass == .compact ? 2 : settings.metrics.cardInnerSpacing
                #expect(content.height >= 44)
                #expect(pinned.width <= width + 1)
                #expect(abs(pinned.height - content.height - 2 * margin) < 1)
            }
        }
    }

    private func measure<Content: View>(_ view: Content, width: CGFloat,
                                        heightClass: UserInterfaceSizeClass, settings: DisplaySettings) -> CGSize {
        let host = UIHostingController(rootView: view
            .environmentObject(settings)
            .environment(\.locale, Locale(identifier: "de_DE"))
            .environment(\.verticalSizeClass, heightClass)
            .environment(\.dynamicTypeSize, .accessibility5))
        return host.sizeThatFits(in: CGSize(width: width, height: 1_000))
    }

    @Test(arguments: [CGFloat(280), 360, 540], [false, true])
    func staleAnswerPillAndCalendarRowGrowAtActualWidths(width: CGFloat, large: Bool) throws {
        let original = CompletionTestData.event()
        let response = try PlanningTestSupport.bound(.accepted, event: original)
        let event = try MovieNightEventChange(baseline: original, proposedStart: original.proposedStart.addingTimeInterval(86_400))
            .apply(to: original, actorID: original.proposerUserId)
        let view = VStack(alignment: .leading, spacing: 12) {
            ParticipantStatusPill(name: "Ein vollständiger langer Mitgliedsname", status: .needsAnswer)
            MovieNightEventRow(event: event, responses: [response], memberIDs: [original.proposerUserId, UUID()])
        }
        .environmentObject(DisplaySettings.transient())
        .environment(\.dynamicTypeSize, large ? .accessibility5 : .large)
        .environment(\.cachedImageClient, CachedImageClient(load: { _, _ in throw URLError(.notConnectedToInternet) }))
        let host = UIHostingController(rootView: view)
        let first = host.sizeThatFits(in: CGSize(width: width, height: 100_000))
        #expect(first.width.isFinite)
        #expect(first.width <= width + 1)
        #expect(first.height > 50)
        let second = host.sizeThatFits(in: CGSize(width: width, height: 200_000))
        let heightDifference = abs(first.height - second.height)
        #expect(heightDifference <= 1)
    }
}
