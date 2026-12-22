#if DEBUG && targetEnvironment(simulator)
import Foundation
internal import SwiftUI
import Testing
import UIKit
@testable import filmfreaks

@MainActor
@Suite(.serialized)
struct ContentLibraryThemeHostingTests {
    private typealias Preset = DisplaySettings.AppearancePreset

    @Test func bothThemesKeepRealBacklogActionsApartAtNarrowAndRegularTextSizes() async throws {
        try requireIsolation()
        for preset in [Preset.redCarpet, .driveIn] {
            for size in [DynamicTypeSize.large, .accessibility3] {
                let layout = RecommendationLayout(width: 320, size: size, adapted: size.isAccessibilitySize)
                layout.display.applyPreset(preset)
                try await layout.checkLibrary()
            }
        }
    }

    @Test func captionSizesFollowMetadataRatingAndPosterSwitches() throws {
        try requireIsolation()
        let display = DisplaySettings.transient()
        var film = Movie(title: "Der lange Weg zurück in die Stadt, in der wir uns zum ersten Mal begegnet sind",
                         year: "2025", ratings: [Rating(reviewerName: "Marc", scores: [.music: 3])],
                         watchedLocation: "Freilichtkino am See", suggestedBy: "Mira")
        film.watchedDate = nil
        for preset in [Preset.redCarpet, .driveIn] {
            display.applyPreset(preset)
            display.ratingDisplayMode = .fazitAverage
            let row = ContentMovieRowView(movie: film, ownRatingStatus: .submitted)
            let baseline = measure(row, display, width: 320)
            let large = measure(row, display, width: 320, large: true)
            #expect(large.height > baseline.height)
            display.showSuggestedBy = true
            display.showWatchedLocation = true
            let extended = measure(row, display, width: 320, large: true)
            #expect(extended.height > large.height)
            display.showRatings = false
            let hidden = measure(row, display, width: 320, large: true)
            #expect(hidden.height < extended.height)
            let compact = ContentCompactMovieRowView(movie: film, ownRatingStatus: .submitted)
            let withPoster = measure(compact, display, width: 320, large: true)
            display.showPosterInCompactList = false
            let noPoster = measure(compact, display, width: 320, large: true)
            #expect(withPoster.height > noPoster.height)
            #expect(film.watchedDate == nil)
        }
    }

    @Test func missingPostersGridBadgesAndEmptyBacklogGrowWithoutClipping() throws {
        try requireIsolation()
        let display = DisplaySettings.transient()
        let movie = Movie(title: "Die letzte Vorstellung vor der Sommerpause", year: "2026", tmdbRating: 8.6)
        for preset in [Preset.redCarpet, .driveIn] {
            display.applyPreset(preset)
            let empty = ContentMovieItemsEmptyView(state: .emptySource, isBacklog: true)
            let small = measure(empty, display, width: 270)
            let large = measure(empty, display, width: 270, large: true)
            #expect(large.height > small.height)
            let grid = ContentPosterGridCellView(movie: movie, ownRatingStatus: .missing)
            for badge in RatingBadgeStyle.allCases {
                display.ratingBadgeStyle = badge
                for size in [DynamicTypeSize.large, .accessibility3] {
                    let width = ContentLibraryStyle.gridMinimum(display.posterGridMetrics, size: size)
                    let cell = measure(grid, display, width: width, large: size.isAccessibilitySize)
                    #expect(cell.height > width * 1.5)
                }
            }
        }
    }

    @Test func swappingPresetsInPlaceRetainsTheThreePosterRequests() async throws {
        try requireIsolation()
        let host = PosterConsumerTestHost()
        defer { host.close() }
        host.settings.applyPreset(.redCarpet)
        let trace = LibraryPosterTrace()
        try await host.show(LibraryPosterTriplet(trace: trace))
        let paths = ["normal.png", "compact.png", "grid.png"]
        try await dataSafetyEventually("Die drei lokalen Poster müssen geladen sein.") {
            trace.style == .redCarpet && paths.allSatisfy { host.probe.last($0) != nil }
        }
        let count = host.probe.phases.filter { $0.1 == .loading }.count
        host.settings.applyPreset(.driveIn)
        try await dataSafetyEventually("Die montierte Sammlung muss Drive-In zeigen.") { trace.style == .driveIn }
        try host.expectTarget("normal.png", points: CGSize(width: 50, height: 75))
        try host.expectTarget("compact.png", points: CGSize(width: 34, height: 50))
        try host.expectTarget("grid.png", points: CGSize(width: 140, height: 210))
        let updated = host.probe.phases.filter { $0.1 == .loading }.count
        #expect(updated == count)
    }

    private func requireIsolation() throws {
        let runtime = DataSafetyRuntime.currentSnapshot
        try #require(runtime.launchDecision.mode == .testing)
        try #require(runtime.requiresIsolation && !runtime.allowsLiveServices)
    }

    private func measure<Content: View>(_ view: Content, _ display: DisplaySettings, width: CGFloat,
                                        large: Bool = false) -> CGSize {
        let access = MovieDetailAccessibilitySettings(reduceMotion: large, reduceTransparency: large,
                                                      increasedContrast: large)
        let page = view.environmentObject(display)
            .environment(\.colorScheme, display.preferredColorScheme ?? .light)
            .environment(\.movieDetailAccessibilityOverride, access)
            .environment(\.cachedImageClient, CachedImageClient(load: { _, _ in .data(ImageArtworkTestSupport.png) }))
            .dynamicTypeSize(large ? .accessibility3 : .large)
            .fontDesign(display.preferredFontDesign)
        let size = UIHostingController(rootView: page).sizeThatFits(in: CGSize(width: width, height: 50_000))
        #expect(size.width.isFinite && size.width > 0 && size.width <= width + 1)
        #expect(size.height.isFinite && size.height >= 44 && size.height < 50_000)
        return size
    }
}
#endif
