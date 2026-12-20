import Foundation
import UIKit
internal import SwiftUI
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightCompletionLayoutTests {
    @Test(arguments: [CGFloat(280), 360, 540], [false, true])
    func realFieldsAndFeedbackGrowWithinTheOfferedWidth(width: CGFloat, large: Bool) async throws {
        let icon = UIImage(systemName: MovieNightCompletionFieldsView.withoutMovieSymbol)
        #expect(icon != nil, "Das System muss das Symbol für „Ohne Film abschließen“ laden können.")
        let f = try CompletionWorkflowFixture()
        try await f.seed()
        var movie = f.backlog
        movie.title = Array(repeating: "Ein vollständiger langer Filmtitel", count: 5).joined(separator: " ")
        movie.posterPath = nil
        f.movies.backlogMovies = [movie]
        let form = try MovieNightCompletionFormModel(event: f.event, coordinator: f.coordinator)
        form.edit { $0.location = Array(repeating: "Ein längerer bestätigter Ort", count: 3).joined(separator: " ") }
        let settings = DisplaySettings(defaults: f.resources.defaults)
        let fields = MovieNightCompletionFieldsView(model: form)
            .environmentObject(f.movies!)
            .environmentObject(settings)
            .environment(\.cachedImageClient, CachedImageClient(load: { _, _ in throw URLError(.notConnectedToInternet) }))
            .environment(\.dynamicTypeSize, large ? .accessibility5 : .large)
            .environment(\.movieDetailAccessibilityOverride, MovieDetailAccessibilitySettings(
                reduceMotion: true, reduceTransparency: true, increasedContrast: true))
        let host = UIHostingController(rootView: fields)
        let size = host.sizeThatFits(in: CGSize(width: width, height: 100_000))
        #expect(size.width.isFinite && size.height.isFinite)
        #expect(size.width > 0 && size.width <= width + 1)
        #expect(size.height > 250)
        let taller = host.sizeThatFits(in: CGSize(width: width, height: 200_000))
        #expect(abs(taller.height - size.height) <= 1)
        #expect(try f.journal.entries().isEmpty)
        #expect(f.movies.movies == [f.watched] && f.movies.backlogMovies == [movie])
        #expect(f.control.reached.isEmpty && f.movieTransport.batches.isEmpty)
        await f.cleanup()
    }
}
