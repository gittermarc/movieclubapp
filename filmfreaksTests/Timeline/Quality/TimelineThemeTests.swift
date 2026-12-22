#if DEBUG && targetEnvironment(simulator)
import Foundation
internal import SwiftUI
import Testing
import UIKit
@testable import filmfreaks

@MainActor
@Suite(.serialized)
struct TimelineThemeTests {
    @Test func opaqueCardAndWhitePosterLabelsUseIndependentColors() {
        let display = DisplaySettings.transient()
        let standard = TimelineCardInk(palette: nil, onPoster: false)
        #expect(standard.paper == Color(.secondarySystemBackground))
        #expect(standard.title == .primary && standard.metadata == .primary)
        for preset in [DisplaySettings.AppearancePreset.redCarpet, .driveIn] {
            display.applyPreset(preset)
            for scheme in [ColorScheme.light, .dark] {
                for high in [false, true] {
                    for opaque in [false, true] {
                        let context = AppearanceTestContext(scheme, high: high, opaque: opaque)
                        let palette = context.resolve(display.surfaceStyle, display, accent: .currentSetting)
                        let info = TimelineCardInk(palette: palette, onPoster: false)
                        let paper = context.sample(info.paper)
                        #expect(info.paper == palette.card && paper.opacity == 1)
                        #expect(context.sample(info.title).ratio(over: paper) >= 4.5)
                        #expect(context.sample(info.metadata).ratio(over: paper) >= 4.5)
                        let fill = context.sample(info.rating.fill)
                        #expect(context.sample(info.rating.foreground).ratio(over: fill) >= 4.5)
                        let poster = TimelineCardInk(palette: palette, onPoster: true)
                        #expect(poster.title == .white && poster.metadata == .white)
                        #expect(poster.rating.foreground == .white)
                    }
                }
            }
        }
    }

    @Test func nativeMeasurementMatchesSeparatedInformationAtBothTextSizes() throws {
        let movie = TimelineQualityTestSupport.movie(longText: true)
        let info = TimelineQualityTestSupport.presentation(movie)
        #expect(info.title == TimelineQualityTestSupport.longTitle)
        #expect(info.locationText == TimelineQualityTestSupport.longLocation)
        #expect(info.ratingText != nil)
        for preset in [DisplaySettings.AppearancePreset.redCarpet, .driveIn] {
            let display = DisplaySettings.transient()
            display.applyPreset(preset)
            var heights: [CGFloat] = []
            for size in [DynamicTypeSize.large, .accessibility5] {
                func measure(onPoster: Bool) throws -> CGSize {
                    let content = TimelineCardInformationView(presentation: info, onPoster: onPoster)
                        .modifier(MovieDetailAppearance())
                        .environmentObject(display)
                        .environment(\.colorScheme, display.preferredColorScheme ?? .light)
                    return try TimelineQualityTestSupport.measure(content, width: 320, size: size, opaque: true)
                }
                let measurement = try measure(onPoster: true)
                let visible = try measure(onPoster: false)
                #expect(visible.height > 0 && visible.height.isFinite && visible.width <= 320.5)
                #expect(abs(measurement.height - visible.height) < 0.5)
                heights.append(visible.height)
            }
            #expect(heights[1] > heights[0])
        }
    }

    @Test func liveSurfaceRoundTripPreservesProfileRangeAndPublishedMonths() async throws {
        let f = try RatingContinuationTestFixture(useCloud: false)
        defer { f.dispose() }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let builds = TestEventCounter()
        let model = TimelineViewModel(initialFilterMode: .range, initialSelectedRange: .all,
            calendar: calendar, todayProvider: { Date(timeIntervalSince1970: 1_728_000_000) },
            snapshotBuilder: { movies, mode, range, year, today, calendar in
                builds.increment()
                return TimelineSnapshotBuilder.build(movies: movies, filterMode: mode,
                    selectedRange: range, selectedYear: year, today: today, calendar: calendar)
            })
        let display = DisplaySettings.transient()
        display.applyPreset(.redCarpet)
        let context = f.movies.ratingWriteContext
        let probe = AppearanceHostProbe()
        let page = NavigationStack { TimelineView(viewModel: model) }
            .background { AppearanceHostedPage(sink: probe).hidden() }
            .environmentObject(f.movies)
            .environmentObject(f.users)
            .environment(\.cachedImageClient, CachedImageClient(load: { _, _ in throw URLError(.cancelled) }))
            .environment(\.calendar, calendar)
            .environment(\.timeZone, calendar.timeZone)
            .movieClubAppearance(display)
            .environment(\.colorScheme, .dark)
        let host = try SettledHostingWindow(rootView: page, viewport: CGSize(width: 320, height: 640))
        defer { host.close() }
        try await host.show()
        try await dataSafetyEventually("Die beiden datierten Filme müssen im selben Monat erscheinen.") {
            probe.sample?.canvas == [27, 11, 20] && model.snapshot(for: context)?.filteredMovies.count == 2
        }
        let before = try #require(model.snapshot(for: context))
        let initial = try #require(probe.sample)
        #expect(before.monthGroups.count == 1 && builds.value == 1)
        for style in [AppearanceSurfaceStyle.driveIn, .redCarpet] {
            display.surfaceStyle = style
            let expected = style == .driveIn ? [9, 22, 50] : initial.canvas
            try await dataSafetyEventually("Die neue Fläche muss im geöffneten Fenster ankommen.") {
                probe.sample?.canvas == expected
            }
            host.view.layoutIfNeeded()
            #expect(probe.sample?.identity == initial.identity)
            #expect(model.snapshot(for: context) == before && builds.value == 1)
            #expect(model.filterMode == .range && model.selectedRange == .all)
            #expect(f.users.selectedUser?.id == f.member.id)
        }
        model.setSelectedRange(.last30)
        try await dataSafetyEventually("Nur der echte Wechsel des Zeitraums muss die leere Ansicht laden.") {
            model.snapshot(for: context)?.monthGroups.isEmpty == true
        }
        #expect(builds.value == 2)
    }
}
#endif
