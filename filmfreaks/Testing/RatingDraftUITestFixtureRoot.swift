#if DEBUG
internal import SwiftUI

/// Runs production list actions, detail and rating flow against isolated stores.
@MainActor
struct RatingDraftUITestFixtureRoot: View {
    @StateObject private var fixture = RatingDraftUITestFixture()

    var body: some View {
        RatingDraftUITestMovieList(fixture: fixture)
            .frame(maxWidth: RatingDraftUITestConfiguration.usesNarrowScreen ? 320 : .infinity)
            .frame(maxWidth: .infinity)
            .environmentObject(fixture.movieStore)
            .environmentObject(fixture.userStore)
            .environmentObject(fixture.displaySettings)
            .dynamicTypeSize(RatingDraftUITestConfiguration.usesAccessibilityText ? .accessibility2 : .large)
    }
}
#endif
