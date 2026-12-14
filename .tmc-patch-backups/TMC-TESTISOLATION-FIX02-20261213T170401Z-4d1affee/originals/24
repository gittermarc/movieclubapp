import Foundation
import UIKit
internal import SwiftUI
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightPlanningLayoutTests {
    @Test(arguments: [CGFloat(280), 360, 540], [false, true])
    func staleAnswerPillAndCalendarRowGrowAtActualWidths(width: CGFloat, large: Bool) throws {
        let resources = DataSafetyResources(component: "planning-layout")
        defer { try? resources.dispose() }
        let original = CompletionTestData.event()
        let response = try PlanningTestSupport.bound(.accepted, event: original)
        let event = try MovieNightEventChange(baseline: original, proposedStart: original.proposedStart.addingTimeInterval(86_400))
            .apply(to: original, actorID: original.proposerUserId)
        let view = VStack(alignment: .leading, spacing: 12) {
            ParticipantStatusPill(name: "Ein vollständiger langer Mitgliedsname", status: .needsAnswer)
            MovieNightEventRow(event: event, responses: [response], memberIDs: [original.proposerUserId, UUID()])
        }
        .environmentObject(DisplaySettings(defaults: resources.defaults))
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
