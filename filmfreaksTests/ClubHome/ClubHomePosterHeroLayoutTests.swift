internal import SwiftUI
import UIKit
import Testing
@testable import filmfreaks

@MainActor
struct ClubHomePosterHeroLayoutTests {
    @Test func completeLongTitlesIncreaseNaturalHeight() {
        let short = height(title: "Ein Film", width: 340)
        let long = height(title: longTitle, width: 340)
        #expect(long > short)
        #expect(long.isFinite)
    }

    @Test(arguments: [280.0, 340.0, 760.0])
    func accessibilityTextAndAbsentPosterKeepFiniteNaturalLayout(width: Double) {
        let standard = height(title: longTitle, width: width)
        let large = height(title: longTitle, width: width, textSize: .accessibility3)
        #expect(large > standard)
        #expect(large.isFinite)
    }

    @Test func posterAvailabilityDoesNotChangeTheCardOrItsActionsGeometry() {
        let missing = height(title: longTitle, width: 340)
        let available = height(title: longTitle, width: 340, path: "/local.png")
        #expect(abs(missing - available) < 1)
    }

    private var longTitle: String {
        "Ein außergewöhnlich langer vollständiger Filmtitel für unseren nächsten gemeinsamen Filmabend mit allen Mitgliedern und ihren unvergesslichen Geschichten"
    }

    private func height(title: String, width: Double, textSize: DynamicTypeSize = .large,
                        path: String? = nil) -> CGFloat {
        let fixture = ClubHomeTestFixture()
        let base = fixture.event(1)
        let event = ClubHomeMovieNightInput(id: base.id, groupId: base.groupId,
            proposedStart: base.proposedStart, proposerUserId: base.proposerUserId,
            proposerName: base.proposerName, status: .scheduled,
            suggestedMovie: MovieNightMovieRef(movieId: UUID(), title: title, year: "2030", posterPath: path, tmdbId: nil))
        let snapshot = ClubHomeSnapshotBuilder.build(input: fixture.input(events: [event]))
        let suite = "club-poster-layout-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        let host = UIHostingController(rootView: ClubHomeNextMovieNightView(snapshot: snapshot)
            .environmentObject(DisplaySettings(defaults: defaults))
            .environment(\.dynamicTypeSize, textSize)
            .environment(\.cachedImageClient, CachedImageClient(load: { _, _ in
                .data(ImageArtworkTestSupport.png)
            })))
        return host.sizeThatFits(in: CGSize(width: width, height: 20_000)).height
    }
}
