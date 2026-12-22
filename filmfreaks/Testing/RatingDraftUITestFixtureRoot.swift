#if DEBUG
import Foundation
internal import SwiftUI

/// Runs production list actions, detail and rating flow against isolated stores.
@MainActor
struct RatingDraftUITestFixtureRoot: View {
    @StateObject private var fixture = RatingDraftUITestFixture()

    var body: some View {
        fixtureContent
            .frame(maxWidth: RatingDraftUITestConfiguration.usesNarrowScreen ? 320 : .infinity)
            .frame(maxWidth: .infinity)
            .environmentObject(fixture)
            .environmentObject(fixture.movieStore)
            .environmentObject(fixture.userStore)
            .environmentObject(fixture.movieFeedback)
            .movieClubAppearance(fixture.displaySettings)
            .environment(\.locale, Locale(identifier: "de_DE"))
            .defaultAppStorage(RatingDraftUITestConfiguration.defaults)
            .environment(\.movieDetailAccessibilityOverride, MovieDetailAccessibilitySettings(
                reduceMotion: RatingDraftUITestConfiguration.reducesMotion,
                reduceTransparency: RatingDraftUITestConfiguration.reducesTransparency,
                increasedContrast: RatingDraftUITestConfiguration.detailHighContrast
                    || RatingDraftUITestConfiguration.editorHighContrast
            ))
            .dynamicTypeSize(textSize)
    }

    private var textSize: DynamicTypeSize {
        guard RatingDraftUITestConfiguration.usesAccessibilityText else { return .large }
        return RatingDraftUITestConfiguration.editorCinemaPreset == nil ? .accessibility2 : .accessibility5
    }

    @ViewBuilder
    private var fixtureContent: some View {
        if RatingDraftUITestConfiguration.usesDetailHierarchy {
            MovieDetailUITestGallery(fixture: fixture)
        } else {
            RatingDraftUITestMovieList(fixture: fixture)
        }
    }
}
#endif
