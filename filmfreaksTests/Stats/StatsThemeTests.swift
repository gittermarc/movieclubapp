#if DEBUG && targetEnvironment(simulator)
import Foundation
internal import SwiftUI
import Testing
import UIKit
@testable import filmfreaks

@MainActor
@Suite(.serialized)
struct StatsThemeTests {
    @Test func mountedDashboardReusesTheCalculationUntilItsRatingSourceChanges() async throws {
        let fixture = try RatingContinuationTestFixture(useCloud: false)
        defer { fixture.dispose() }
        let display = DisplaySettings.transient()
        display.applyPreset(.redCarpet)
        let builds = TestEventCounter()
        let model = StatsViewModel(debounceNanos: 0, snapshotBuilder: { inputs in
            builds.increment()
            return StatsIncrementalTestSupport.build(inputs)
        }, popularityClient: .statsTestEmpty)
        let details = StatsPersonDetailsModel(fetchDetails: { _ in throw URLError(.cancelled) })
        let probe = AppearanceHostProbe()
        let page = NavigationStack {
            StatsView(viewModel: model, personDetails: details)
        }
        .background { AppearanceHostedPage(sink: probe).hidden() }
        .environmentObject(fixture.movies)
        .environmentObject(fixture.users)
        .movieClubAppearance(display)
        .environment(\.colorScheme, .dark)
        let host = try SettledHostingWindow(rootView: page, viewport: CGSize(width: 320, height: 720))
        defer { host.close() }
        try await host.show()
        try await dataSafetyEventually("Bordeaux und lokale Statistik") {
            probe.sample?.canvas == [27, 11, 20] && model.snapshotInputs != nil && model.updateTask == nil
        }
        let original = try #require(model.snapshotInputs)
        let identity = try #require(probe.sample?.identity)
        let ids = model.snapshot.filteredMovies.map(\.id)
        let trends = model.snapshot.monthTrends
        let generation = model.buildGeneration
        let datedIDs = fixture.initialMovies.filter { $0.watchedDate != nil }.map(\.id)
        let count = trends.reduce(0) { $0 + $1.movieCount }
        #expect(Set(ids) == Set(datedIDs) && count == 2)
        for style in [AppearanceSurfaceStyle.driveIn, .redCarpet] {
            display.surfaceStyle = style
            let expected = style == .driveIn ? [9, 22, 50] : [27, 11, 20]
            try await dataSafetyEventually("Flächenwechsel im sichtbaren Dashboard") {
                probe.sample?.canvas == expected
            }
            #expect(probe.sample?.identity == identity)
            #expect(model.buildGeneration == generation && model.snapshotInputs == original)
            #expect(model.snapshot.filteredMovies.map(\.id) == ids)
            #expect(model.snapshot.monthTrends == trends && fixture.users.selectedUser?.id == fixture.member.id)
            #expect(builds.value == 1)
        }
        display.ratingDisplayMode = original.ratingDisplayMode == .fazitAverage ? .ratingAverage : .fazitAverage
        try await dataSafetyEventually("Andere Bewertungsquelle löst einen echten Neuaufbau aus") {
            model.snapshotInputs?.ratingDisplayMode == display.ratingDisplayMode && model.updateTask == nil
        }
        #expect(builds.value == 2)
    }

    @Test func filterAndTrendValuesUseReadableOpaquePairs() {
        let display = DisplaySettings.transient()
        for preset in [DisplaySettings.AppearancePreset.redCarpet, .driveIn] {
            display.applyPreset(preset)
            for scheme in [ColorScheme.light, .dark] {
                for high in [false, true] {
                    let context = AppearanceTestContext(scheme, high: high, opaque: high)
                    let palette = context.resolve(display.surfaceStyle, display, accent: .currentSetting)
                    let colors = StatsColors(palette: palette, plain: display.cardStyle == .plain,
                                             environment: context.environment)
                    for selected in [true, false] {
                        let pair = colors.range(selected: selected)
                        #expect(context.sample(pair.foreground).ratio(over: context.sample(pair.fill)) >= 4.5)
                    }
                    for base in [colors.card, colors.inset] {
                        #expect(context.sample(colors.metadata).ratio(over: context.sample(base)) >= 4.5)
                    }
                    for hue in [Color.green, .red, .purple, .blue, .orange] {
                        let surface = context.sample(colors.badge(hue))
                        #expect(surface.opacity == 1)
                        #expect(context.sample(colors.text).ratio(over: surface) >= 4.5)
                        #expect(context.sample(colors.deltaInk(hue)).ratio(over: surface) >= 4.5)
                    }
                    #expect(context.sample(colors.badge(.green)).bytes != context.sample(colors.badge(.red)).bytes)
                }
            }
        }
    }

    @Test func summaryAndMonthActionsPreserveGapsInNumericEvidence() throws {
        var inputs = StatsIncrementalTestSupport.inputs(context: StatsIncrementalTestSupport.context())
        inputs.movies[1].watchedDate = Date(timeIntervalSince1970: 1_773_576_000)
        inputs.movies[1].ratings = [StatsRatingRegressionFixtures.rating(user: 0, comment: "Nur Text")]
        let snapshot = StatsIncrementalTestSupport.build(inputs)
        try #require(snapshot.monthTrends.count == 2)
        #expect(snapshot.monthTrends[0].averageRating == 8)
        #expect(snapshot.monthTrends[1].averageRating == nil)
        for preset in [DisplaySettings.AppearancePreset.redCarpet, .driveIn] {
            let display = DisplaySettings.transient()
            display.applyPreset(preset)
            for width in [CGFloat(280), 320] {
                let content = VStack {
                    StatsOverviewSummaryView(snapshot: snapshot, ratingDisplayMode: inputs.ratingDisplayMode,
                                             mostRecentDateText: "15. März 2026")
                    StatsMonthActions(entries: snapshot.moviesPerMonth) { _ in }
                }
                .modifier(MovieDetailAppearance())
                .environmentObject(display)
                .environment(\.colorScheme, display.preferredColorScheme ?? .light)
                .environment(\.dynamicTypeSize, .accessibility5)
                let size = UIHostingController(rootView: content).sizeThatFits(in: CGSize(width: width, height: 50_000))
                #expect(size.width <= width + 1 && size.height.isFinite && size.height > 188)
            }
        }
    }

    @Test func ratingIconKeepsOneTouchTargetForWritingAndEditingInEveryPreset() {
        let members = StatsIncrementalTestSupport.users
        let users = UserStore(testUsers: members, selectedUser: members[0])
        let display = DisplaySettings.transient()
        let movies = [Movie(title: "Ein Film ohne Beitrag", year: "2026"), StatsIncrementalTestSupport.movies[0]]
        for preset in DisplaySettings.AppearancePreset.allCases {
            display.applyPreset(preset)
            let scheme = display.preferredColorScheme ?? .light
            let palette = AppearanceTestContext(scheme).resolve(display.surfaceStyle, display, accent: .currentSetting)
            for (movie, title) in zip(movies, ["Jetzt bewerten", "Bewertung bearbeiten"]) {
                let action = ContentMovieRatingActionTitle.make(for: movie, selectedUser: users.selectedUser, members: members)
                #expect(action == title)
                let control = ContentMovieRatingAction(movie: movie, onRateMovie: { _ in Issue.record("Unerwartete Aktion") },
                                                       surfacePalette: palette.shellSurface)
                    .environmentObject(users)
                    .movieClubAppearance(display)
                    .environment(\.colorScheme, scheme)
                    .environment(\.dynamicTypeSize, .accessibility5)
                let size = UIHostingController(rootView: control).sizeThatFits(in: CGSize(width: 320, height: 500))
                #expect(abs(size.width - 44) < 1 && abs(size.height - 44) < 1)
            }
        }
    }
}

#endif
