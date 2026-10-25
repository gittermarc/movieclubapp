import Foundation
import UIKit
internal import SwiftUI
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightSchedulingLayoutTests {
    @Test(arguments: [CGFloat(280), 360, 540, 760], [false, true])
    func confirmationKeepsTheWholeDateCountsAndExplanationAtNarrowAndSplitWidths(width: CGFloat, large: Bool) async throws {
        try await withMovieNightEditFixture { f in
            var event = f.event
            event.suggestedMovie = nil
            try await f.seedEditEvent(event)
            let form = try f.schedulingForm()
            let settings = DisplaySettings(defaults: f.resources.defaults)
            let content = MovieNightSchedulingSummaryView(model: form)
                .environmentObject(settings)
                .environment(\.dynamicTypeSize, large ? .accessibility5 : .large)
                .environment(\.movieDetailAccessibilityOverride, MovieDetailAccessibilitySettings(
                    reduceMotion: true, reduceTransparency: true, increasedContrast: true))
            let host = UIHostingController(rootView: content)
            let size = host.sizeThatFits(in: CGSize(width: width, height: 100_000))
            #expect(size.width.isFinite && size.height.isFinite)
            #expect(size.width > 0 && size.width <= width + 1 && size.height > 100)
            let second = host.sizeThatFits(in: CGSize(width: width, height: 200_000))
            #expect(abs(second.height - size.height) <= 1)
            let saved = try await f.local.loadConfirmed()
            #expect(saved.planningRecords.isEmpty)
            #expect(f.movies.movies.first?.watchedDate == nil)
        }
    }
}
