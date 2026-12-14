import Foundation
import Testing
internal import SwiftUI
import UIKit
@testable import filmfreaks

@MainActor
struct ClubHomeSupportingLayoutTests {
    private let fixture = ClubHomeTestFixture()
    private let longTitle = "Ein außergewöhnlich langer vollständiger Filmtitel mit vielen Worten für eine gut lesbare persönliche Aufgabe in einem schmalen Fenster"

    @Test func ratingTitlesAndLargeTextHaveNaturalHeightsAndPosterFailureDoesNotMoveActions() {
        let short = ratingHeight(title: "Film")
        let long = ratingHeight(title: longTitle)
        let large = ratingHeight(title: longTitle, textSize: .accessibility3)
        #expect(long > short)
        #expect(large > long)
        #expect(large.isFinite)
        let poster = ratingHeight(title: longTitle, path: "/local.png")
        #expect(abs(poster - long) < 1)
    }

    @Test func responsesActivitiesAndYearSummaryRemainFiniteAtNarrowAccessibilityWidths() {
        let night = ClubHomeSnapshotBuilder.build(input: fixture.input(events: [fixture.event(1)])).nextMovieNight!
        let activity = UnifiedGroupActivityEvent(movieEvent: GroupActivityEvent(kind: .movieRated,
            date: fixture.now, actorName: fixture.member.name, actorId: fixture.member.id,
            movieId: fixture.uuid(1), movieTitle: longTitle, movieYear: "2026", posterPath: "/local.png", ratingValue: 8))
        let goal = ClubHomeYearlyGoal(year: 2026, watchedCount: 72, target: 50, isSuggestedDefault: false)
        let view = VStack(alignment: .leading) {
            ClubHomePendingNightLabel(night: night)
            ClubHomeActivityLabel(event: activity, context: fixture.context())
            ClubHomeYearlySummaryView(goal: goal, undatedMovieCount: 2)
        }
        for width in [280.0, 340.0, 760.0] {
            let normal = height(view, width: width, textSize: .large)
            let large = height(view, width: width, textSize: .accessibility3)
            #expect(normal.isFinite && normal > 0)
            #expect(large.isFinite && large > normal)
        }
    }

    private func ratingHeight(title: String, path: String? = nil, textSize: DynamicTypeSize = .large) -> CGFloat {
        var movie = fixture.movie(1, title: title)
        movie.posterPath = path
        return height(ClubHomeRatingRow(movie: movie, context: fixture.context(), onOpen: {}),
                      width: 300, textSize: textSize)
    }

    private func height<V: View>(_ view: V, width: Double, textSize: DynamicTypeSize) -> CGFloat {
        let suite = "club-supporting-layout-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        let host = UIHostingController(rootView: view
            .environmentObject(DisplaySettings(defaults: defaults))
            .environment(\.dynamicTypeSize, textSize)
            .environment(\.cachedImageClient, CachedImageClient(load: { _, target in
                let bitmap = try await ImagePreparationWorker.shared.prepare(ImageArtworkTestSupport.png,
                    target: target ?? ImageArtworkTestSupport.target)
                return .bitmap(bitmap)
            })))
        return host.sizeThatFits(in: CGSize(width: width, height: 30_000)).height
    }
}
