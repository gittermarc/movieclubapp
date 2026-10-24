import Foundation
import UIKit
internal import SwiftUI
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightEditLayoutTests {
    @Test(arguments: [CGFloat(280), 360, 540, 760], [false, true])
    func fieldsAndSummaryFitNarrowAndSplitWidthsWithNaturalAccessibleHeights(width: CGFloat, large: Bool) async throws {
        try await withMovieNightEditFixture { f in
            var movie = f.backlog
            movie.title = Array(repeating: "Ein vollständiger langer Filmtitel", count: 4).joined(separator: " ")
            movie.posterPath = nil
            f.movies.backlogMovies = [movie]
            var event = f.event
            event.suggestedMovie = MovieNightMovieRef(movie: movie)
            event.note = Array(repeating: "Eine gut lesbare mehrzeilige Notiz", count: 4).joined(separator: " ")
            try await f.seedEditEvent(event)
            let form = try f.editForm()
            form.edit { $0.start = event.proposedStart.addingTimeInterval(86_400) }
            let settings = DisplaySettings(defaults: f.resources.defaults)
            let fields = MovieNightEditFieldsView(model: form)
                .environmentObject(settings)
                .environment(\.cachedImageClient, CachedImageClient(load: { _, _ in throw URLError(.notConnectedToInternet) }))
                .environment(\.dynamicTypeSize, large ? .accessibility5 : .large)
                .environment(\.movieDetailAccessibilityOverride, MovieDetailAccessibilitySettings(
                    reduceMotion: true, reduceTransparency: true, increasedContrast: true))
            let host = UIHostingController(rootView: fields)
            let measured = host.sizeThatFits(in: CGSize(width: width, height: 100_000))
            #expect(measured.width.isFinite && measured.height.isFinite)
            #expect(measured.width > 0 && measured.width <= width + 1)
            #expect(measured.height > 350)
            let second = host.sizeThatFits(in: CGSize(width: width, height: 200_000))
            #expect(abs(second.height - measured.height) <= 1)
            let saved = try await f.local.loadConfirmed()
            #expect(saved.planningRecords.isEmpty)
            #expect(try f.journal.entries().isEmpty)
            #expect(f.movies.movies.first?.watchedDate == nil)
        }
    }

    @Test func conflictComparisonKeepsTheCurrentCompleteNoteAtAccessibilitySize() async throws {
        try await withMovieNightEditFixture { f in
            let form = try f.editForm()
            form.edit { $0.note = "Meine lokale Eingabe" }
            var foreign = f.event
            foreign.note = Array(repeating: "Eine ausführliche neuere Notiz zum Vergleich", count: 10).joined(separator: " ")
            try await f.seedEditEvent(foreign)
            #expect(form.requiresReview)
            let settings = DisplaySettings(defaults: f.resources.defaults)
            let content = MovieNightEditConflictView(model: form)
                .environmentObject(settings).environment(\.dynamicTypeSize, .accessibility5)
            let host = UIHostingController(rootView: content)
            let size = host.sizeThatFits(in: CGSize(width: 280, height: 100_000))
            #expect(size.width <= 281 && size.height > 500)
            #expect(form.draft.note == "Meine lokale Eingabe" && form.baseline == f.event)
            let saved = try await f.local.loadConfirmed()
            #expect(saved.planningRecords.isEmpty)
        }
    }
}
