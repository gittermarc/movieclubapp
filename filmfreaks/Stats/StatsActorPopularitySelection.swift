import Foundation

nonisolated enum StatsActorPopularitySelection {
    /// Keep every actor tied at the old visible-limit frequency. This is
    /// deliberately not a hard person/request limit; the existing store batches.
    static func personIDs(from actors: [ActorEntry], visibleLimit: Int) -> [Int] {
        guard !actors.isEmpty else { return [] }
        let limit = max(1, visibleLimit)
        if actors.count <= limit { return actors.map { $0.personId } }
        let threshold = actors[limit - 1].count
        return actors.filter { $0.count >= threshold }.map { $0.personId }
    }
}
