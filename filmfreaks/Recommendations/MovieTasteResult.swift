import Foundation

/// One value per supported member. Opposition can coexist with a mean of zero.
nonisolated struct MovieTasteConsensus: Equatable, Sendable {
    let values: [UUID: Double]
    let audienceCount: Int
    let mean: Double?
    let positiveCount: Int
    let negativeCount: Int

    var coverage: Double? {
        audienceCount > 0 ? Double(values.count) / Double(audienceCount) : nil
    }

    var hasConflict: Bool { positiveCount > 0 && negativeCount > 0 }

    init(values: [UUID: Double], audienceCount: Int) {
        self.values = values
        self.audienceCount = audienceCount
        let ordered = values.keys.sorted { $0.uuidString < $1.uuidString }.compactMap { values[$0] }
        mean = RatingCalculation.average(ordered).map { MovieTasteHeuristic.centered($0) }
        positiveCount = ordered.filter { $0 > 0 }.count
        negativeCount = ordered.filter { $0 < 0 }.count
    }
}

nonisolated struct MovieTasteResult: Equatable, Sendable {
    let version: Int
    let scope: MovieTasteScope
    let audience: MovieTasteAudience
    let profiles: [UUID: MovieTasteProfile]
    let membersWithNumbers: Set<UUID>
    let features: [MovieTasteFeature: MovieTasteConsensus]

    /// Local evidence only. Average hits within a role, then roles within a
    /// member, then members. Never add correlated hits or rescan the history.
    func match(_ facts: Set<MovieTasteFeature>) -> MovieTasteConsensus {
        let ordered = facts.sorted { lhs, rhs in
            if lhs.role != rhs.role { return lhs.role.rawValue < rhs.role.rawValue }
            return lhs.id < rhs.id
        }
        var matches: [UUID: [MovieTasteRole: [Double]]] = [:]
        for feature in ordered {
            guard let evidence = features[feature] else { continue }
            for (id, value) in evidence.values {
                matches[id, default: [:]][feature.role, default: []].append(value)
            }
        }
        let values = matches.compactMapValues { roles -> Double? in
            let means = MovieTasteRole.allCases.compactMap { role in
                RatingCalculation.average(roles[role] ?? [])
            }
            return RatingCalculation.average(means).map { MovieTasteHeuristic.centered($0) }
        }
        return MovieTasteConsensus(values: values, audienceCount: profiles.count)
    }
}
