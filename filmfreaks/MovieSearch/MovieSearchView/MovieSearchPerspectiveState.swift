import Foundation

/// One owner per search model, including the time between two sheet presentations.
/// A variety change invalidates actions but never restarts a read or a request.
@MainActor
final class MovieSearchPerspectiveState {
    let profile = MovieSearchProfileGuard()
    private(set) var current = MovieRecommendationPerspective.club
    private(set) var generation = UUID()
    private(set) var actions = UUID()
    private var anchors: [MovieRecommendationPerspective: Int] = [:]

    func select(_ next: MovieRecommendationPerspective, saving anchor: Int?) -> Int? {
        anchors[current] = anchor
        current = next
        generation = UUID()
        renewActions()
        return anchors[next]
    }

    func reset() {
        anchors.removeAll()
        current = .club
        generation = UUID()
        renewActions()
    }

    func renewActions() {
        actions = UUID()
    }
}
