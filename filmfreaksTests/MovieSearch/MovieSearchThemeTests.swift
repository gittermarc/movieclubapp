import Foundation
internal import SwiftUI
import Testing
@testable import filmfreaks

@MainActor
@Suite(.serialized)
struct MovieSearchThemeTests {
    @Test func searchInksControlsAndOpaqueFallbacksUseResolvedRoles() throws {
        let display = DisplaySettings.transient()
        for preset in DisplaySettings.AppearancePreset.allCases {
            display.applyPreset(preset)
            for scheme in [ColorScheme.light, .dark] {
                for high in [false, true] {
                    for opaque in [false, true] {
                        let context = AppearanceTestContext(scheme, high: high, opaque: opaque)
                        let palette = context.resolve(display.surfaceStyle, display, accent: .currentSetting)
                        let colors = MovieSearchColors(palette: palette.shellSurface)
                        if preset != .redCarpet && preset != .driveIn {
                            #expect(colors.palette == nil)
                            #expect(colors.option(selected: true) == nil)
                            continue
                        }
                        let surface = try #require(colors.palette)
                        #expect(colors.usesGradient == (!high && !opaque))
                        #expect(colors.surface(.cards) == surface.card)
                        #expect(context.sample(colors.surface(.plain)).opacity == 0)
                        #expect(colors.skeleton == (high || opaque ? surface.metadata : surface.softAccent))
                        for background in [surface.canvas, surface.header, surface.card, surface.inset, surface.softAccent] {
                            let base = context.sample(background)
                            #expect(base.opacity == 1)
                            for ink in [colors.text, colors.metadata, surface.accent] {
                                #expect(context.sample(ink).ratio(over: base) >= 4.5)
                            }
                            #expect(context.sample(surface.controlOutline).ratio(over: base) >= 3)
                        }
                        let selected = try #require(colors.option(selected: true))
                        let idle = try #require(colors.option(selected: false))
                        #expect(selected.fill == surface.selection.fill && idle.fill == surface.card)
                        for pair in [selected, idle, try #require(surface.primaryAction),
                                     try #require(surface.actionColors(.secondary, enabled: true)),
                                     try #require(surface.actionColors(.secondary, enabled: false))] {
                            let fill = context.sample(pair.fill)
                            #expect(fill.opacity == 1)
                            #expect(context.sample(pair.foreground).ratio(over: fill) >= 4.5)
                        }
                    }
                }
            }
        }
    }

    @Test func failedContinuationPreservesRowsAndOnlyRetriesItsOwnPage() async throws {
        var requests: [Int] = []
        let model = MovieSearchLifecycleTestSupport.model(search: { text, page in
            #expect(text == "Abend")
            requests.append(page)
            if requests.count == 2 { throw URLError(.notConnectedToInternet) }
            return MovieSearchLifecycleTestSupport.response(id: 700 + page, page: page)
        })
        model.startSearch(query: "Abend", reset: true)
        let initial = try #require(model.searchTask)
        await initial.value
        model.selectedSort = .yearNewest
        model.scrollPositionID = 701
        model.startLoadMore(query: "Abend")
        let failed = try #require(model.paginationTask)
        await failed.value
        #expect(model.errorMessage == "Du bist offline. Prüfe deine Internetverbindung.")
        #expect(model.results.map(\.id) == [701])
        #expect(model.currentPage == 1 && model.scrollPositionID == 701)
        model.startLoadMore(query: "Anderer Titel")
        #expect(model.paginationTask == nil)
        model.startLoadMore(query: "Abend")
        #expect(model.errorMessage == nil)
        model.startLoadMore(query: "Abend")
        let retry = try #require(model.paginationTask)
        await retry.value
        #expect(requests == [1, 2, 2])
        #expect(model.results.map(\.id) == [701, 702])
        #expect(model.scrollPositionID == 701 && model.selectedSort == .yearNewest)
        #expect(model.query == "Abend" && model.currentPage == 2)
        #expect(!model.canLoadMore(query: "Abend"))
    }

    @Test func firstPageFailureAndEmptyResponseAreDifferentStates() async throws {
        var requests = 0
        let model = MovieSearchLifecycleTestSupport.model(search: { _, page in
            requests += 1
            if requests == 1 { throw URLError(.timedOut) }
            return TMDbSearchResponse(page: page, results: [], total_pages: 1, total_results: 0)
        })
        model.startSearch(query: "Premiere", reset: true)
        let first = try #require(model.searchTask)
        await first.value
        #expect(model.results.isEmpty && model.errorMessage == "Fehler bei der Suche. Bitte später nochmal versuchen.")
        model.startSearch(query: model.query, reset: true)
        let next = try #require(model.searchTask)
        await next.value
        #expect(model.results.isEmpty && model.errorMessage == nil)
        #expect(requests == 2)
    }
}
