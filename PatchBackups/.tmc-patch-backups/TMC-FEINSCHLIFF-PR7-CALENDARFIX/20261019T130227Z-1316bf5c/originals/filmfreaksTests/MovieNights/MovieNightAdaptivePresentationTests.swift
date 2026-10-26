import Foundation
import UIKit
internal import SwiftUI
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightAdaptivePresentationTests {
    @Test(arguments: [CGFloat(280), 360, 540], [false, true])
    func calendarHasNaturalHeightAtActualWidthsAndTextSizes(width: CGFloat, large: Bool) throws {
        let resources = DataSafetyResources(component: "planning-calendar-layout")
        defer { try? resources.dispose() }
        let settings = DisplaySettings(defaults: resources.defaults)
        let day = Calendar.current.startOfDay(for: .now)
        let content = MovieNightCalendarMonthView(monthAnchor: day, selectedDay: .constant(day), events: [])
        let size = measure(content, width: width, large: large, reduced: true, settings: settings)
        #expect(size.width <= width + 1 && size.height > 44 && size.height.isFinite)
    }

    @Test func longRouletteTitlesHaveNaturalStageAndResultHeights() throws {
        let resources = DataSafetyResources(component: "planning-roulette-layout")
        defer { try? resources.dispose() }
        let settings = DisplaySettings(defaults: resources.defaults)
        let candidate = makeCandidate()
        let strip = MovieRouletteSpinStripView(displayCandidates: [candidate], activeDisplayIndex: 0,
            isSpinning: false, winningCandidateId: candidate.id, sourceTitle: "Lokale Auswahl")
        let normal = measure(strip, width: 800, large: false, reduced: false, settings: settings)
        let quiet = measure(strip, width: 320, large: true, reduced: true, settings: settings)
        #expect(normal.width <= 801 && normal.height > 260)
        #expect(quiet.width <= 321 && quiet.height > 260 && quiet.height.isFinite)
        let result = MovieRouletteResultCard(candidate: candidate, sourceTitle: "Lokale Auswahl",
            message: "Ein vollständiges lokales Ergebnis mit einem langen Gruppen- und Auswahlnamen.",
            onSuggestMovieNight: {}, onSpinAgain: {}, onRemoveWinnerAndSpinAgain: nil)
        let resultSize = measure(result, width: 280, large: true, reduced: true, settings: settings)
        #expect(resultSize.width <= 281 && resultSize.height > 260 && resultSize.height.isFinite)
    }

    @Test func aSingleRemainingActionStillHasItsFullHitArea() throws {
        let resources = DataSafetyResources(component: "planning-single-action")
        defer { try? resources.dispose() }
        let settings = DisplaySettings(defaults: resources.defaults)
        let actions = MovieNightAdaptiveRow(primaryMinimum: 140, spacing: 10, forceVertical: true) {
            Button("Nochmal drehen") {}.frame(minHeight: 44)
        }
        let size = measure(actions, width: 280, large: true, reduced: true, settings: settings)
        #expect(size.width <= 281 && size.height >= 44)
    }

    @Test func widthAndAccessibilityChangesDoNotStartOrResetASpin() async throws {
        let resources = DataSafetyResources(component: "planning-spin-lifecycle")
        defer { try? resources.dispose() }
        let settings = DisplaySettings(defaults: resources.defaults)
        let model = MovieRouletteViewModel()
        var movie = Movie(title: makeCandidate().title, year: "2026")
        movie.groupId = "local"
        model.update(backlogMovies: [movie], currentGroupId: "local", currentGroupName: "Lokale Gruppe", presets: [])
        let original = model.candidates
        for reduced in [false, true] {
            _ = measure(MovieRouletteStageCard(viewModel: model), width: 280, large: reduced,
                reduced: reduced, settings: settings)
        }
        #expect(!model.isSpinning && model.winningCandidate == nil && model.candidates == original)
        model.spin()
        defer { model.resetForGroupActivation() }
        await Task.yield()
        let position = model.activeDisplayIndex
        let strip = model.displayCandidates
        for reduced in [false, true] {
            for width in [CGFloat(280), 900] {
                _ = measure(MovieRouletteStageCard(viewModel: model), width: width, large: reduced,
                    reduced: reduced, settings: settings)
            }
        }
        #expect(model.isSpinning && model.winningCandidate == nil)
        #expect(model.candidates == original && model.displayCandidates == strip)
        #expect(model.activeDisplayIndex == position)
    }

    private func measure<Content: View>(_ content: Content, width: CGFloat, large: Bool, reduced: Bool,
                                       settings: DisplaySettings) -> CGSize {
        let host = UIHostingController(rootView: content.environmentObject(settings)
            .environment(\.dynamicTypeSize, large ? .accessibility5 : .large)
            .environment(\.movieDetailAccessibilityOverride, MovieDetailAccessibilitySettings(
                reduceMotion: reduced, reduceTransparency: reduced, increasedContrast: reduced)))
        return host.sizeThatFits(in: CGSize(width: width, height: 100_000))
    }

    private func makeCandidate() -> MovieRouletteCandidate {
        MovieRouletteCandidate(movieRef: MovieNightMovieRef(movieId: UUID(),
            title: Array(repeating: "Ein sehr langer vollständiger Filmtitel", count: 6).joined(separator: " – "),
            year: "2026", posterPath: nil, tmdbId: nil), addedAt: nil)
    }
}
