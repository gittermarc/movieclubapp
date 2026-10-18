import Foundation

/// Resolves IDs against the freshly loaded current store, never against a payload snapshot.
nonisolated enum AppPushTargetResolver {
    nonisolated struct Resolution: Sendable {
        let destination: AppNavigationIntent
        let rating: MovieRatingFlowRequest?
        let feedback: String?
    }

    static func resolve(_ request: AppPushInbox.Request, context: MovieRatingWriteContext,
                        watchedIDs: Set<UUID>, backlogIDs: Set<UUID>, eventIDs: Set<UUID>) -> Resolution {
        switch request.kind {
        case "movie", "rating":
            guard let id = request.movieID else { return activity() }
            guard watchedIDs.contains(id) || backlogIDs.contains(id) else {
                return activity("Der Film ist in dieser Gruppe nicht mehr verfügbar. Hier findest du die Aktivitäten der Gruppe.")
            }
            let rating = request.kind == "rating" && watchedIDs.contains(id)
                ? MovieRatingFlowRequest(movieId: id, writeContext: context, entry: .allRatings) : nil
            return Resolution(destination: .movie(id), rating: rating, feedback: nil)
        case "movieNightActivity":
            guard let id = request.eventID else { return activity() }
            guard eventIDs.contains(id) else {
                return activity("Der Filmabend ist nicht mehr verfügbar. Hier findest du die Aktivitäten der Gruppe.")
            }
            return Resolution(destination: .movieNight(id), rating: nil, feedback: nil)
        default:
            return activity()
        }
    }

    private static func activity(_ feedback: String? = nil) -> Resolution {
        Resolution(destination: .activity, rating: nil, feedback: feedback)
    }
}
