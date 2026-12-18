#if DEBUG && targetEnvironment(simulator)
import Foundation
internal import SwiftUI
import UIKit
import Testing
@testable import filmfreaks

extension RecommendationLayout {
    func checkEditPicker() async throws {
        try await withMovieNightEditFixture { f in
            let sample = try await MovieNightEditRecommendationFixture(f)
            let session = MovieNightRecommendationSession()
            defer {
                session.stop()
                sample.filters.stop()
            }
            var movie = sample.alternative
            movie.title = title
            f.movies.backlogMovies = [movie]
            sample.updateSource()
            let draft = sample.form.draft
            session.isEnabled = true
            try await measure("Termin", actions: [.nightSwitch, .remove, .candidate],
                              texts: [.nightStatus, .nightReason]) {
                MovieNightEditMoviePicker(probing: sample.form, filters: sample.filters, session: session)
                    .environmentObject(sample.form.movies)
                    .environmentObject(sample.form.users)
            }
            #expect(sample.form.draft == draft)
        }
    }

    func checkPollPicker() async throws {
        try await withPlanningFixture { f in
            let sample = try await FilmPollRecommendationFixture(f)
            let session = MovieNightRecommendationSession()
            defer {
                session.stop()
                sample.filters.stop()
            }
            var movie = sample.action
            movie.title = title
            f.movies.backlogMovies = [movie]
            sample.updateSource()
            let draft = sample.model.draft
            session.isEnabled = true
            try await measure("Abstimmung", actions: [.nightSwitch, .candidate],
                              texts: [.nightStatus, .nightReason]) {
                MovieNightFilmPollCandidatePickerView(
                    probing: sample.model, targets: sample.model.targetEvents,
                    filters: sample.filters, session: session
                )
                .environmentObject(sample.model.movies)
                .environmentObject(sample.model.users)
            }
            #expect(sample.model.draft == draft)
        }
    }
}
#endif
