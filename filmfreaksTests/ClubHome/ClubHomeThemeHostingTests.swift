#if DEBUG && targetEnvironment(simulator)
import Foundation
internal import SwiftUI
import Testing
import UIKit
@testable import filmfreaks

@MainActor
struct ClubHomeThemeHostingTests {
    private typealias Preset = DisplaySettings.AppearancePreset

    @Test func bothThemesKeepFourNaturalSlotsWithNarrowAndWideProposals() throws {
        let snapshot = ClubHomeDashboardTestData.snapshot("full")
        let view = ClubHomeDashboardView(snapshot: snapshot, onMembers: {})
        for preset in [Preset.redCarpet, .driveIn] {
            let display = DisplaySettings.transient()
            display.applyPreset(preset)
            for width in [CGFloat(280), 1_040] {
                let plain = try measure(view, display, width: width)
                let high = try measure(view, display, width: width, high: true)
                let large = try measure(view, display, width: width, high: true, large: true)
                #expect(abs(high.height - plain.height) < 12)
                #expect(large.height > high.height)
            }
            #expect(display.currentPreset == preset)
            #expect(display.defaults == nil)
        }
    }

    @Test func missingImageAndBrokenLocalImageKeepTheHeroSizeAndSpokenTitle() throws {
        let original = ClubHomeDashboardTestData.snapshot("full")
        let absent = ClubHomeDashboardTestData.snapshot("missing-image")
        let night = try #require(original.nextMovieNight)
        let movie = try #require(night.event.suggestedMovie)
        let data = ClubHomeTestFixture()
        let labels = ClubHomeNightText(night: night, context: original.context, calendar: data.calendar,
                                      locale: Locale(identifier: "de_DE"), timeZone: data.calendar.timeZone)
        #expect(labels.actionLabel.contains(movie.title))
        #expect(labels.actionLabel.contains(movie.year))
        #expect(labels.actionLabel.contains(night.clubOwnResponseText))
        for preset in [Preset.redCarpet, .driveIn] {
            let display = DisplaySettings.transient()
            display.applyPreset(preset)
            let first = try measure(ClubHomeNextMovieNightView(snapshot: original), display, width: 340)
            let missing = try measure(ClubHomeNextMovieNightView(snapshot: absent), display, width: 340)
            let broken = try measure(ClubHomeNextMovieNightView(snapshot: original), display,
                                     width: 340, brokenPoster: true)
            #expect(abs(first.height - missing.height) < 1)
            #expect(abs(first.height - broken.height) < 1)
        }
    }

    @Test func noFilmLoadingErrorAndOnboardingGrowWithTextWithoutActivatingActions() throws {
        let data = ClubHomeTestFixture()
        let input = data.input()
        let empty = ClubHomeSnapshotBuilder.build(input: input)
        let missing = ClubHomeDashboardTestData.snapshot("no-film")
        let content = VStack(alignment: .leading) {
            ClubHomeNextMovieNightView(snapshot: empty)
            ClubHomeNextMovieNightView(snapshot: missing)
            ClubHomeStatusView(title: "Club wird geladen", message: "Die Gruppe wird vorbereitet.", isLoading: true)
            ClubHomeNoMovieNightView(isLoading: true, hasRefreshMessage: false)
            ClubHomeNoMovieNightView(isLoading: false, hasRefreshMessage: true)
            ClubHomeRefreshNotice()
            ClubHomeStatusView(title: "Aktualisierung nicht vollständig", message: ClubHomeDashboardTestData.longError)
            ContentOnboardingChecklistView(isExpanded: .constant(true), stepsCompletedCount: 0,
                isGroupStepComplete: false, isMembersStepComplete: false, isFirstMovieStepComplete: false,
                isFirstRatingStepComplete: false, hasAnyMoviesInCurrentGroup: false,
                onTapGroups: { Issue.record("Unexpected group action") },
                onTapMembers: { Issue.record("Unexpected profile action") },
                onTapSearch: { Issue.record("Unexpected search action") })
        }
        let display = DisplaySettings.transient()
        for preset in [Preset.redCarpet, .driveIn] {
            display.applyPreset(preset)
            let normal = try measure(content, display, width: 310)
            let expanded = try measure(content, display, width: 310, high: true, large: true)
            #expect(expanded.height > normal.height)
        }
    }

    /// The local fixture supplies every dependency. No window transition is
    /// necessary for sizeThatFits. Completed image phases are checked in UI tests.
    private func measure<Content: View>(_ view: Content, _ display: DisplaySettings, width: CGFloat,
                                       high: Bool = false, large: Bool = false,
                                       brokenPoster: Bool = false) throws -> CGSize {
        let runtime = DataSafetyRuntime.currentSnapshot
        try #require(runtime.launchDecision.mode == .testing)
        try #require(runtime.requiresIsolation && !runtime.allowsLiveServices)
        let root = ImageArtworkTestSupport.directory()
        let avatars = MemberAvatarImageClient(fileURL: { id, _ in root.appendingPathComponent(id.uuidString) },
            cache: MemberAvatarImageCache(read: { _ in ImageArtworkTestSupport.png }))
        let images = CachedImageClient(load: { _, _ in
            if brokenPoster { throw URLError(.cannotDecodeContentData) }
            return .data(ImageArtworkTestSupport.png)
        })
        let access = MovieDetailAccessibilitySettings(reduceMotion: high, reduceTransparency: high,
                                                       increasedContrast: high)
        let page = view.environmentObject(display)
            .environment(\.colorScheme, display.preferredColorScheme ?? .light)
            .environment(\.movieDetailAccessibilityOverride, access)
            .environment(\.memberAvatarImageClient, avatars)
            .environment(\.cachedImageClient, images)
            .dynamicTypeSize(large ? .accessibility3 : .large)
            .fontDesign(display.preferredFontDesign)
        let size = UIHostingController(rootView: page).sizeThatFits(in: CGSize(width: width, height: 100_000))
        #expect(size.width.isFinite && size.width > 0 && size.width <= width + 1)
        #expect(size.height.isFinite && size.height > 44 && size.height < 100_000)
        return size
    }
}
#endif
