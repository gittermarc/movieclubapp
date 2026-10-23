import Foundation
internal import SwiftUI

@MainActor
struct MovieRatingContinuationAction {
    let model: MovieRatingContinuationModel
    let openNext: @MainActor (UUID) -> Void
}

private nonisolated struct MovieRatingContinuationKey: EnvironmentKey {
    static let defaultValue: MovieRatingContinuationAction? = nil
}

extension EnvironmentValues {
    var movieRatingContinuation: MovieRatingContinuationAction? {
        get { self[MovieRatingContinuationKey.self] }
        set { self[MovieRatingContinuationKey.self] = newValue }
    }
}

/// Observation only. No domain owner or refresh work is created by this view.
@MainActor
struct MovieRatingContinuationScope<Content: View>: View {
    @ObservedObject var model: MovieRatingContinuationModel
    let request: MovieRatingFlowRequest
    @ViewBuilder let content: (MovieRatingContinuationPresentation?) -> Content

    var body: some View { content(model.presentation(for: request)) }
}
