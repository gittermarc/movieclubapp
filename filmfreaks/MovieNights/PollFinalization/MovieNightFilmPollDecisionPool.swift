import Foundation

nonisolated enum MovieNightFilmPollSelectionMethod: String, Codable, Equatable, Sendable {
    case leader, tieChoice, tieRoulette, noVotesRoulette

    var title: String {
        switch self {
        case .leader: return "Eindeutige Führung"
        case .tieChoice: return "Aus dem Gleichstand gewählt"
        case .tieRoulette: return "Unter Gleichstand ausgelost"
        case .noVotesRoulette: return "Ohne Stimmen ausgelost"
        }
    }
}

/// The pool is a value projection. Neither its order nor a spin casts a vote.
nonisolated struct MovieNightFilmPollDecisionPool: Equatable, Sendable {
    let optionIDs: [UUID]
    let hasVotes: Bool
    var isTie: Bool { hasVotes && optionIDs.count > 1 }

    init(evaluation: MovieNightFilmPollEvaluation) {
        let available = evaluation.options.filter(\.isSelectable)
        let maximum = available.map(\.votes).max() ?? 0
        hasVotes = maximum > 0
        optionIDs = available.filter { maximum == 0 || $0.votes == maximum }.map { $0.option.id }
    }

    func validate(optionID: UUID, method: MovieNightFilmPollSelectionMethod) throws {
        guard optionIDs.contains(optionID) else { throw MovieNightPollError.conflict }
        switch method {
        case .leader: guard hasVotes, optionIDs.count == 1 else { throw MovieNightPollError.conflict }
        case .tieChoice, .tieRoulette: guard isTie else { throw MovieNightPollError.conflict }
        case .noVotesRoulette: guard !hasVotes else { throw MovieNightPollError.conflict }
        }
    }
}
