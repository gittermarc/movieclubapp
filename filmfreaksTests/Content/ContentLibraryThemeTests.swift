import Foundation
internal import SwiftUI
import Testing
@testable import filmfreaks

@MainActor
struct ContentLibraryThemeTests {
    private typealias Preset = DisplaySettings.AppearancePreset

    @Test func oneSurfacePerLinkAndOnlyOneCurrentDetail() throws {
        let display = DisplaySettings.transient()
        let current = UUID()
        let other = UUID()
        for preset in [Preset.redCarpet, .driveIn] {
            display.applyPreset(preset)
            let ctx = AppearanceTestContext(display.preferredColorScheme ?? .light)
            let palette = ctx.resolve(display.surfaceStyle, display, accent: .currentSetting)
            let style = ContentLibraryStyle(display: display, palette: palette, detailID: current)
            #expect(style.isSelected(current))
            #expect(!style.isSelected(other))
            #expect(style.edge(for: current) == palette.controlOutline)
            if preset == .redCarpet {
                #expect(ctx.sample(style.canvas).matches(0x1B0B14))
                #expect(ctx.sample(palette.card).matches(0x4B1629))
                #expect(style.divider == nil)
                #expect(style.edge(for: other) == palette.decorativeLine)
                #expect(display.ratingBadgeStyle == .starAndNumber)
            } else {
                #expect(ctx.sample(style.canvas).matches(0xFFF3D6))
                #expect(style.divider == palette.decorativeLine)
                #expect(style.edge(for: other) == nil)
                #expect(display.ratingBadgeStyle == .averagePrefix)
            }
            display.cardStyle = style.cards ? .plain : .cards
            let manual = ContentLibraryStyle(display: display, palette: palette)
            for view in MovieViewStyle.allCases {
                #expect(style.usesCard(view) == (preset == .redCarpet))
                #expect(manual.usesCard(view) != style.usesCard(view))
            }
            #expect(display.surfaceStyle == palette.style)
            #expect(!manual.isSelected(current))
        }
        for preset in [Preset.blockbuster, .filmNoir, .festivalCut, .neonNight] {
            display.applyPreset(preset)
            let standard = AppearanceTestContext(.light).resolve(.standard, display, accent: .currentSetting)
            let style = ContentLibraryStyle(display: display, palette: standard, detailID: current)
            #expect(style.palette == nil && style.edge(for: current) == nil)
            #expect(!style.usesCard(.posterGrid))
            #expect(style.usesCard(.cards) == (display.cardStyle == .cards))
        }
    }

    @Test func captionsActionsSwipeAndSelectionUseReadablePairs() throws {
        let display = DisplaySettings.transient()
        let id = UUID()
        for preset in [Preset.redCarpet, .driveIn] {
            display.applyPreset(preset)
            for scheme in [ColorScheme.light, .dark] {
                for high in [false, true] {
                    let ctx = AppearanceTestContext(scheme, high: high, opaque: high)
                    for accent in [preset.configuration.accentColor, .blue, .yellow] {
                        display.accentColor = accent
                        let palette = ctx.resolve(display.surfaceStyle, display, accent: .currentSetting)
                        let style = ContentLibraryStyle(display: display, palette: palette, detailID: id)
                        let outline = try #require(style.edge(for: id))
                        for surface in [style.canvas, palette.card, palette.softAccent] {
                            let fill = ctx.sample(surface)
                            #expect(fill.opacity == 1)
                            for ink in [style.text, style.metadata, palette.accent] {
                                #expect(ctx.sample(ink).ratio(over: fill) >= 4.5)
                            }
                            #expect(ctx.sample(outline).ratio(over: fill) >= 3)
                        }
                        let swipe = palette.swipeTint(in: ctx.environment)
                        #expect(ctx.sample(.white).ratio(over: ctx.sample(swipe)) >= 4.5)
                    }
                }
            }
        }
    }

    @Test func spokenMetadataHonorsLocalSwitchesUnknownDatesAndIndependentStatus() throws {
        let display = DisplaySettings.transient()
        var movie = Movie(title: "Nebel", year: "2025",
            ratings: [Rating(reviewerName: "Marc", scores: [:], comment: "Nur Text")],
            watchedLocation: "Kino", suggestedBy: "Mira")
        movie.watchedDate = nil
        for preset in [Preset.redCarpet, .driveIn] {
            display.applyPreset(preset)
            for view in MovieViewStyle.allCases {
                let initial = ContentMovieMetadata(movie: movie, display: display, style: view)
                #expect(initial.line == "2025" && initial.suggestion == nil)
                let label = ContentMovieMetadata.linkLabel(movie: movie, status: .submitted,
                                                           display: display, style: view)
                #expect(label == "Nebel, 2025, Von mir bewertet")
                #expect(ContentRatingValuePresentation.forLibrary(movie, display: display) == nil)
            }
            display.showMovieYearInLists = false
            display.showWatchedLocation = true
            display.showSuggestedBy = true
            display.showRatings = false
            for view in MovieViewStyle.allCases {
                let label = ContentMovieMetadata.linkLabel(movie: movie, status: .submitted,
                                                           display: display, style: view)
                #expect(label == "Nebel, Kino, Vorgeschlagen von: Mira, Von mir bewertet")
            }
            #expect(movie.watchedDate == nil)
        }
    }
}
