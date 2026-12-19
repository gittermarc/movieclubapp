import Foundation
internal import SwiftUI

struct YearInReviewDestination: View {
    let opening: YearInReviewOpening
    let clock: YearInReviewClock
    @EnvironmentObject private var movies: MovieStore
    @EnvironmentObject private var users: UserStore
    @State private var model: YearInReviewModel?

    var body: some View {
        Group {
            if let model {
                YearInReviewScreen(model: model)
            } else {
                Text("Wird berechnet")
            }
        }
        .onAppear {
            model = opening.start(movies: movies, users: users, clock: clock)
        }
    }
}

private struct YearInReviewScreen: View {
    @ObservedObject var model: YearInReviewModel

    var body: some View {
        let token = model.generation
        let phase = model.visiblePhase
        let profile = model.profile
        // Keep the title during a year change or rename. A retired profile
        // has already returned to the club before the next view update.
        let showPersonal = model.perspective == .personal && (profile != nil || phase == .loading)
        YearInReviewContentView(
            phase: phase,
            onSelect: { year in model.select(year: year, generation: token) },
            onRetry: {
                guard token == model.generation, model.visiblePhase == .unavailable else { return }
                model.retry()
            },
            profile: profile, personal: model.personal, isPersonalRequested: showPersonal,
            onPerspective: { model.select(perspective: $0, generation: token) }
        )
        .navigationTitle(showPersonal ? "Mein Jahr" : "Unser Jahr")
    }
}
