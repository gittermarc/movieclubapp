#if DEBUG
internal import SwiftUI

/// Runs production list actions, detail and rating flow against isolated stores.
@MainActor
struct RatingDraftUITestFixtureRoot: View {
    @StateObject private var fixture = RatingDraftUITestFixture()

    var body: some View {
        RatingDraftUITestMovieList(fixture: fixture)
            .environmentObject(fixture.movieStore)
            .environmentObject(fixture.userStore)
            .environmentObject(fixture.displaySettings)
    }
}
#endif
