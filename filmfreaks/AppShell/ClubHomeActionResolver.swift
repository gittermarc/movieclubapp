import Foundation

/// A read-only admission boundary over the same projection used by Home.
/// MovieNightMovieRef is intentionally never consulted for a writable film.
nonisolated enum ClubHomeActionResolver {
    enum Resolution: Equatable, Sendable {
        case navigate(AppNavigationIntent)
        case unavailable(String)
    }

    static func resolve(_ request: ClubHomeActionRequest, input: ClubHomeSnapshotInput?) -> Resolution {
        guard let input, input.context == request.context else {
            return .unavailable("Gruppe oder Profil wurde geändert. Bitte öffne die Aktion erneut im Club.")
        }
        switch request.action {
        case .calendar: return .navigate(.calendar)
        case .roulette: return .navigate(.roulette)
        case .discover: return .navigate(.discover(focusSearch: true))
        case .activity: return .navigate(.activity)
        case .goals: return .navigate(.statistics(.goals))
        case .tasteDynamics:
            guard input.sourceState.isCollectionAvailable,
                  ClubHomeSnapshotBuilder.build(input: input).insight != nil else {
                return .unavailable("Diese Erkenntnis ist inzwischen nicht mehr verfügbar. Im Club findest du den aktuellen Stand.")
            }
            return .navigate(.statistics(.tasteDynamics))
        case .allResponses:
            guard input.context.hasPersonalContext else {
                return .unavailable("Wähle zuerst dein Profil, um deine offenen Antworten zu sehen.")
            }
            return .navigate(.pendingMovieNightResponses)
        case .missingRatings:
            guard input.context.hasPersonalContext, input.sourceState.isCollectionAvailable else {
                return .unavailable("Deine fehlenden Bewertungen sind gerade nicht verfügbar. Prüfe Profil und Datenstatus im Club.")
            }
            return .navigate(.moviesMissingOwnRatings)
        case .ownRating(let movieID):
            guard input.movies.contains(where: { $0.id == movieID }) else {
                return .unavailable("Dieser Film ist nicht mehr in eurer Gesehen-Sammlung verfügbar.")
            }
            guard input.sourceState.isCollectionAvailable,
                  ClubHomeSnapshotBuilder.containsMissingRating(movieID, input: input) else {
                return .unavailable("Für diesen Film ist keine eigene Bewertung mehr offen. Im Club findest du deine aktuellen Aufgaben.")
            }
            return .navigate(.rating(MovieRatingFlowRequest(
                movieId: movieID, writeContext: request.context.writeContext, entry: .ownRating
            )))
        case .movieNight(let eventID):
            guard ClubHomeSnapshotBuilder.containsUpcomingEvent(eventID, input: input) else {
                return .unavailable("Dieser Filmabend ist nicht mehr verfügbar oder liegt inzwischen in der Vergangenheit. Öffne den Kalender für den aktuellen Stand.")
            }
            return .navigate(.movieNight(eventID))
        }
    }
}
