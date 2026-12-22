#if DEBUG && targetEnvironment(simulator)
import Foundation
internal import SwiftUI
import Testing
import UIKit
@testable import filmfreaks

@MainActor
@Suite(.serialized)
struct GoalsThemeTests {
    @Test func onlyAnExplicitTargetCanBeReachedAndItsTrackRemainsDistinct() {
        let suggested = GoalProgressView(value: 1, explicitTarget: false)
        let partial = GoalProgressView(value: 0.9, explicitTarget: true)
        let completed = GoalProgressView(value: 1, explicitTarget: true)
        #expect(!suggested.isReached && !partial.isReached && completed.isReached)
        let display = DisplaySettings.transient()
        for preset in [DisplaySettings.AppearancePreset.redCarpet, .driveIn] {
            display.applyPreset(preset)
            for scheme in [ColorScheme.light, .dark] {
                for high in [false, true] {
                    let context = AppearanceTestContext(scheme, high: high, opaque: true)
                    let palette = context.resolve(display.surfaceStyle, display, accent: .currentSetting)
                    let surface = context.sample(display.cardStyle == .plain ? palette.canvas : palette.card)
                    #expect(context.sample(palette.controlOutline).ratio(over: surface) >= 3)
                    #expect(context.sample(palette.accent).ratio(over: context.sample(palette.inset)) >= 3)
                    #expect(context.sample(palette.accent).ratio(over: context.sample(palette.softAccent)) >= 4.5)
                }
            }
        }
    }

    @Test func narrowYearAndCustomCardsGrowAtMaximumTypeWithoutChangingTheGoal() throws {
        let runtime = DataSafetyRuntime.currentSnapshot
        try #require(runtime.launchDecision.mode == .testing && runtime.requiresIsolation && !runtime.allowsLiveServices)
        let goal = ViewingCustomGoal(type: .director,
            rule: .director(id: 1, name: "Eine Regisseurin mit einem ungewöhnlich langen Namen", profilePath: nil),
            target: 20, startYear: 2026, durationYears: 3)
        let cards = VStack {
            GoalsYearlyGoalCardView(selectedYear: .constant(2026), yearOptions: [2026, 2025],
                moviesInSelectedYear: [], yearlyTarget: 50, onSetYearlyTarget: { _ in
                    Issue.record("Die Darstellung darf kein Jahresziel speichern.")
                }, yearlyProgress: 0, hasExplicitTarget: false)
            GoalsCustomGoalCardView(goal: goal, selectedYear: 2026, matches: [],
                onEdit: { _ in Issue.record("Bearbeiten") }, onDelete: { _ in Issue.record("Löschen") },
                onShowDetail: { _ in Issue.record("Öffnen") })
        }
        for preset in DisplaySettings.AppearancePreset.allCases {
            let display = DisplaySettings.transient()
            display.applyPreset(preset)
            let page = cards.modifier(MovieDetailAppearance())
                .environmentObject(display)
                .environment(\.colorScheme, display.preferredColorScheme ?? .light)
            let regular = try RatingQualityLayoutSupport.measure(page, width: 288)
            let largest = try RatingQualityLayoutSupport.measure(page, width: 288, size: .accessibility5, opaque: true)
            #expect(regular.width <= 289 && largest.width <= 289)
            #expect(regular.height > 100 && largest.height.isFinite && largest.height > regular.height)
        }
    }

    @Test func openKeywordFormDoesNotStartANewSearchOnSurfaceChanges() async throws {
        let display = DisplaySettings.transient()
        display.applyPreset(.redCarpet)
        let probe = AppearanceHostProbe()
        let field = Binding<String>(get: { "Zeitreise" }, set: { _ in Issue.record("Suchtext wurde verändert.") })
        let page = Form {
            CustomGoalKeywordSection(keywordQuery: field, isSearchingKeyword: .constant(false),
                keywordResults: .constant([]), selectedKeywordId: .constant(42),
                selectedKeywordName: .constant("Zeitreise"),
                onQueryChanged: { _ in Issue.record("Erneute Suche beim Farbwechsel.") })
        }
        .modifier(MovieDetailForm())
        .background { AppearanceHostedPage(sink: probe).hidden() }
        .movieClubAppearance(display)
        .environment(\.colorScheme, .dark)
        let host = try SettledHostingWindow(rootView: page, viewport: CGSize(width: 320, height: 640))
        defer { host.close() }
        try await host.show()
        try await dataSafetyEventually("Die Zielfläche muss aufgelöst sein.") {
            probe.sample?.canvas == [27, 11, 20]
        }
        let original = try #require(probe.sample)
        display.surfaceStyle = .driveIn
        try await dataSafetyEventually("Die Zielsuche bleibt im bestehenden Formular.") {
            probe.sample?.canvas == [9, 22, 50]
        }
        host.view.layoutIfNeeded()
        #expect(probe.sample?.identity == original.identity)
        #expect(host.appearances == 1 && host.departures == 0)
    }
}
#endif
