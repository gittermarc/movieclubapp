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
        .navigationTitle("Unser Jahr")
        .onAppear {
            model = opening.start(movies: movies, users: users, clock: clock)
        }
    }
}

private struct YearInReviewScreen: View {
    @ObservedObject var model: YearInReviewModel

    var body: some View {
        let token = model.generation
        YearInReviewContentView(
            phase: model.visiblePhase,
            onSelect: { year in model.select(year: year, generation: token) },
            onRetry: {
                guard token == model.generation, model.visiblePhase == .unavailable else { return }
                model.retry()
            }
        )
    }
}
