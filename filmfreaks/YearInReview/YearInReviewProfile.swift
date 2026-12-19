import Foundation

nonisolated enum YearInReviewPerspective: Equatable, Sendable {
    case club
    case personal
}

nonisolated struct YearInReviewProfile: Equatable, Sendable {
    let id: UUID
    let name: String
}

/// Names belong to this opening, never to the statistical report.
nonisolated struct YearInReviewDirectory: Sendable {
    let names: [UUID: String]
    let uniqueNames: [UUID: String]

    init(members: [User]) {
        let byName = Dictionary(grouping: members) { StableID.canonical($0.name) }
        let byID = Dictionary(grouping: members, by: \.id)
        let available: [UUID: String] = byID.compactMapValues { rows in
            guard rows.count == 1, let member = rows.first else { return nil }
            return member.name.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        names = available
        uniqueNames = available.filter { entry in
            let key = StableID.canonical(entry.value)
            return !key.isEmpty && byName[key]?.count == 1
        }
    }

    func profile(for id: UUID) -> YearInReviewProfile? {
        guard let name = names[id] else { return nil }
        return YearInReviewProfile(id: id, name: name.isEmpty ? "Ausgewähltes Mitglied" : name)
    }
}

nonisolated struct YearInReviewPersonalSnapshot: Equatable, Sendable {
    let report: YearInReviewPersonalReport
    let filmTitles: [UUID: String]
    let peerNames: [UUID: String]
    var comparison: YearInReviewComparison? = nil
}
