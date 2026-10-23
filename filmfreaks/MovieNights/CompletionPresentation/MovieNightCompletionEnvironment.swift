import Foundation
internal import SwiftUI

private nonisolated struct MovieNightCompletionServiceKey: EnvironmentKey {
    static let defaultValue: MovieNightCompletionCoordinator? = nil
}

private nonisolated struct MovieNightPresentationDateKey: EnvironmentKey {
    static let defaultValue: Date? = nil
}

nonisolated struct MovieNightRatingAction: Sendable {
    let perform: @MainActor @Sendable (MovieNightRatingRoute) -> Void
    @MainActor func callAsFunction(_ route: MovieNightRatingRoute) { perform(route) }
}

private nonisolated struct MovieNightRatingActionKey: EnvironmentKey {
    static let defaultValue = MovieNightRatingAction(perform: { _ in })
}

extension EnvironmentValues {
    var movieNightPresentationDate: Date? {
        get { self[MovieNightPresentationDateKey.self] }
        set { self[MovieNightPresentationDateKey.self] = newValue }
    }

    var movieNightCompletion: MovieNightCompletionCoordinator? {
        get { self[MovieNightCompletionServiceKey.self] }
        set { self[MovieNightCompletionServiceKey.self] = newValue }
    }

    var movieNightRatingAction: MovieNightRatingAction {
        get { self[MovieNightRatingActionKey.self] }
        set { self[MovieNightRatingActionKey.self] = newValue }
    }
}
