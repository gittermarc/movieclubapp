import Foundation

/// One full membership index per projection. The audience never participates
/// in ownership resolution, even when it contains only one of two namesakes.
nonisolated struct MovieTasteReviewerIndex {
    let memberIDs: Set<UUID>
    private let byName: [String: [User]]
    private let groupKey: String
    private var legacyKeys: [Data: UUID] = [:]

    init(members: [User], groupID: String?) {
        let byID = Dictionary(grouping: members, by: \.id)
        memberIDs = Set(byID.compactMap { id, rows in rows.count == 1 ? id : nil })
        byName = Dictionary(grouping: members) { StableID.canonical($0.name) }
        groupKey = GroupScopedStorage.syncGroupKey(for: groupID)
    }

    mutating func resolve(_ ratings: [Rating]) -> [UUID: MovieTasteContribution] {
        var identified: [UUID: Rating] = [:]
        var legacy: [String: [Rating]] = [:]
        for rating in ratings {
            let name = StableID.canonical(rating.reviewerName)
            guard let id = rating.reviewerId else {
                if !name.isEmpty { legacy[name, default: []].append(rating) }
                continue
            }
            guard memberIDs.contains(id) else { continue }
            // Some historical readers persisted the merge key on the rating.
            // It can support only the same member after full legacy resolution.
            if id == legacyKey(for: name) {
                guard let matches = byName[name], matches.count == 1, matches.first?.id == id else { continue }
                var copy = rating
                copy.reviewerId = nil
                legacy[name, default: []].append(copy)
                continue
            }
            if let old = identified[id], !Self.replaces(old.updatedAt, with: rating.updatedAt) {
                continue
            }
            identified[id] = rating
        }

        var result = identified.mapValues { MovieTasteContribution($0, ownership: .reviewerID) }
        for (name, rows) in legacy {
            // These are complete buckets, not a selection of preferred names.
            guard let members = byName[name], members.count == 1, let member = members.first,
                  memberIDs.contains(member.id), result[member.id] == nil,
                  let row = OwnMovieRatingResolver.rating(
                    in: rows, selectedUser: member, members: members
                  ) else { continue }
            result[member.id] = MovieTasteContribution(row, ownership: .uniqueLegacyName)
        }
        return result
    }

    private mutating func legacyKey(for name: String) -> UUID {
        // Swift String equality folds canonically equivalent Unicode spellings.
        // StableID hashes exact UTF-8 bytes, so this cache must distinguish them.
        let bytes = Data(name.utf8)
        if let key = legacyKeys[bytes] { return key }
        let key = StableID.deterministicUUID(forName: name, groupId: groupKey)
        legacyKeys[bytes] = key
        return key
    }

    /// Same tie policy as StatsSnapshotBuilder+TasteDynamics. Preserve the
    /// original array order until this decision, including for text reviews.
    private static func replaces(_ previous: Date?, with next: Date?) -> Bool {
        guard let previous else { return true }
        guard let next else { return false }
        return next >= previous
    }
}
