import Foundation

/// The concrete local decision frozen by one explicitly started spin.
/// Published film-poll winner pools use their existing PR-09 proof instead.
nonisolated struct MovieRouletteDecision: Equatable, Sendable {
    let movieRefs: [MovieNightMovieRef]
    let poolRevision: UUID
    let filterRevision: UUID
    let activationRevision: UUID
}
