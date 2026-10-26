import Foundation

nonisolated struct MovieNightPollFinalizationSource: Equatable, Sendable {
    let poll: MovieNightPoll
    let ballots: [MovieNightPollBallot]
}

/// Extra capability on the existing movie-night writer. This is neither a
/// separate transport queue nor an independent domain refresh owner.
@MainActor
protocol MovieNightPollFinalizationCloudWriting {
    func readFinalizationSource(groupID: String, pollID: UUID,
        isCurrent: @escaping @MainActor () -> Bool) async throws -> MovieNightPollFinalizationSource
    func claimFinalization(_ plan: MovieNightPollFinalizationPlan,
        isCurrent: @escaping @MainActor () -> Bool) async throws -> MovieNightPoll
    func checkFinalizationTarget(_ plan: MovieNightPollFinalizationPlan, poll: MovieNightPoll,
        isCurrent: @escaping @MainActor () -> Bool) async throws
    func deliverFinalization(_ plan: MovieNightPollFinalizationPlan,
        isCurrent: @escaping @MainActor () -> Bool) async throws -> MovieNightPoll
    func authorizeFilmApplication(_ plan: MovieNightPollFinalizationPlan,
        application: MovieNightFilmPollApplication,
        isCurrent: @escaping @MainActor () -> Bool) async throws -> MovieNightPoll
    func readFilmFinalizationTarget(_ plan: MovieNightPollFinalizationPlan,
        isCurrent: @escaping @MainActor () -> Bool) async throws -> MovieNightEvent
}

extension MovieNightPollFinalizationCloudWriting {
    func authorizeFilmApplication(_ plan: MovieNightPollFinalizationPlan,
        application: MovieNightFilmPollApplication,
        isCurrent: @escaping @MainActor () -> Bool) async throws -> MovieNightPoll {
        throw MovieNightPollError.invalidContext
    }

    func readFilmFinalizationTarget(_ plan: MovieNightPollFinalizationPlan,
        isCurrent: @escaping @MainActor () -> Bool) async throws -> MovieNightEvent {
        throw MovieNightPollError.invalidContext
    }
}

nonisolated enum MovieNightPollFinalizationCloudError: Error, Equatable, LocalizedError {
    case sourceConflict
    case targetConflict
    case ambiguousMissingTarget

    var errorDescription: String? {
        switch self {
        case .sourceConflict:
            return "Diese Abstimmung wurde inzwischen geändert, beendet oder anders festgelegt. Bitte synchronisieren und den aktuellen Stand prüfen."
        case .targetConflict:
            return "Der reservierte Filmabend wurde inzwischen anders angelegt, bearbeitet oder abgeschlossen. Die Übernahme pausiert und überschreibt ihn nicht."
        case .ambiguousMissingTarget:
            return "Die Zustellung des Filmabends wurde bereits begonnen, der Abend ist aber nicht vorhanden. Ob er später gelöscht wurde, ist nicht belegbar. Die Übernahme pausiert; bitte den synchronisierten Gruppenstand prüfen."
        }
    }
}
