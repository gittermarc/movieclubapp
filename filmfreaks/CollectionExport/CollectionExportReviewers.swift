import Foundation

/// Ownership is per position. A rating UUID may appear several times, even for different people.
nonisolated struct CollectionExportAttribution {
    let owners: [UUID?]
    let hasAmbiguousOwnRatings: Bool
}

nonisolated struct CollectionExportReviewers {
    private let members: [User]
    private let uniqueMembers: [UUID: User]
    private let uniqueNames: [String: User]
    private let migratedIDs: Set<UUID>
    private let groupKey: String
    private var legacyKeys: [Data: UUID] = [:]

    init(members: [User], groupID: String?) {
        self.members = members
        uniqueMembers = Dictionary(grouping: members, by: \.id).compactMapValues { rows in
            rows.count == 1 ? rows.first : nil
        }
        uniqueNames = Dictionary(grouping: members, by: { StableID.canonical($0.name) }).compactMapValues { rows in
            rows.count == 1 ? rows.first : nil
        }
        // Only the historical hash uses this storage key. PR01 already checked the group.
        let key = GroupScopedStorage.syncGroupKey(for: groupID)
        groupKey = key
        // A stored spelling may have changed since the member acquired a legacy ID.
        migratedIDs = Set(members.compactMap { member -> UUID? in
            let name = StableID.canonical(member.name)
            let spellings = [name, name.precomposedStringWithCanonicalMapping,
                             name.decomposedStringWithCanonicalMapping]
            let isLegacy = spellings.contains {
                member.id == StableID.deterministicUUID(forName: $0, groupId: key)
            }
            return isLegacy ? member.id : nil
        })
    }

    func currentProfile(_ selected: User?) throws -> User {
        guard let selected, let current = uniqueMembers[selected.id] else {
            throw CollectionExportProjectionError.profileRequired
        }
        return current
    }

    mutating func resolve(_ ratings: [Rating], personal: User?) throws -> CollectionExportAttribution {
        var owners = [UUID?](repeating: nil, count: ratings.count)
        var direct = Set<UUID>()
        var candidates: [String: [Int]] = [:]
        var evidence = ratings
        var ambiguous = false
        let personalName = personal.map { StableID.canonical($0.name) }

        for (index, row) in ratings.enumerated() {
            try Task.checkCancellation()
            let name = StableID.canonical(row.reviewerName)
            if let id = row.reviewerId {
                if !migratedIDs.contains(id), id != legacyKey(for: name) {
                    if uniqueMembers[id] != nil {
                        direct.insert(id)
                        owners[index] = id
                    }
                    // Never let an unknown reviewer ID fall through to name matching.
                    continue
                }
                // Synthetic keys are name evidence at most. Retain the original for the ID check below.
                evidence[index].reviewerId = nil
                if id == personal?.id, name != personalName { ambiguous = true }
            }
            if !name.isEmpty { candidates[name, default: []].append(index) }
        }

        for (name, positions) in candidates {
            try Task.checkCancellation()
            if let personalName, name != personalName { continue }
            // Resolve against the entire film and roster, without a draft baseline.
            guard positions.count == 1, let index = positions.first,
                  let member = uniqueNames[name], uniqueMembers[member.id] != nil,
                  !direct.contains(member.id),
                  ratings[index].reviewerId == nil || ratings[index].reviewerId == member.id,
                  case .rating = OwnMovieRatingResolver.resolution(
                    in: evidence, selectedUser: member, members: members
                  ) else {
                if name == personalName { ambiguous = true }
                continue
            }
            owners[index] = member.id
        }
        return CollectionExportAttribution(owners: owners, hasAmbiguousOwnRatings: ambiguous)
    }

    private mutating func legacyKey(for name: String) -> UUID {
        // Canonically equivalent Swift strings can have different UTF-8 bytes in the original seed.
        let bytes = Data(name.utf8)
        if let key = legacyKeys[bytes] { return key }
        let key = StableID.deterministicUUID(forName: name, groupId: groupKey)
        legacyKeys[bytes] = key
        return key
    }
}
