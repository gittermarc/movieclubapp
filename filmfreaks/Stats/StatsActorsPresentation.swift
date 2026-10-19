import Foundation

nonisolated struct StatsActorsPresentation: Equatable {
    nonisolated enum Phase: String, Sendable { case local, loading, complete, unavailable }

    var actors: [ActorEntry] = []
    var popularity: [Int: Double] = [:]
    var phase: Phase = .local
    var hasPendingOrder = false

    static let empty = StatsActorsPresentation()
}
