#if targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct CollectionExportOwnershipTests {
    private typealias Club = YearInReviewHistory

    @Test func namesakesKeepSeparateKeysAndEveryDirectPositionDespiteSharedRowIDs() async throws {
        let first = User(id: Club.a.id, name: "Jan")
        let second = User(id: Club.b.id, name: "Jan")
        let rows = [
            Club.row(51, second, 2, updated: Club.now),
            Club.row(51, first, 9, name: "Alter Name", updated: Club.now),
            Club.row(51, second, nil, comment: "Fremder Text", updated: Club.now),
            Club.row(51, first, nil, comment: "Eigener Text", updated: Club.now)
        ]
        let result = try await project([rows, [rows[1]]], members: [first, second], selected: first)
        #expect(result.all.map(\.profileKey) == ["P000001", "P000002", "P000001", "P000002", "P000002"])
        #expect(result.mine.map(\.profileKey) == ["P000001", "P000001", "P000001"])
        #expect(result.mine.map(\.ratingKey) == ["R000001", "R000002", "R000003"])
        #expect(result.mine.map(\.reviewerName) == ["Alter Name", "Jan", "Alter Name"])
        #expect(result.mine.map(\.fazitScore) == [9, nil, 9])
        #expect(result.mine.map(\.comment) == [nil, "Eigener Text", nil])
        #expect(!result.ambiguous)
    }

    @Test func aUniqueLegacyRowUsesTheCurrentRosterAndRetainsItsSpelling() async throws {
        let renamed = User(id: Club.a.id, name: "Marie")
        let old = Club.row(51, nil, 4, name: Club.a.name)
        let current = Club.row(51, nil, nil, name: "  MARIE\n", comment: "Text")
        let direct = Club.row(51, renamed, 7, name: "Früher")
        let result = try await project([[old, current], [direct]], members: [renamed], selected: Club.a)
        #expect(result.all.map(\.profileKey) == [nil, "P000001", "P000001"])
        #expect(result.mine.map(\.reviewerName) == ["  MARIE\n", "Früher"])
        #expect(result.mine.map(\.profileKey) == ["P000001", "P000001"])
    }

    @Test(arguments: [false, true])
    func legacyNeverSupplementsADirectOwnerRegardlessOfPosition(legacyFirst: Bool) async throws {
        let direct = Club.row(51, Club.a, 5, name: "Alt")
        let legacy = Club.row(51, nil, 9, name: " A ", updated: Club.now)
        let rows = legacyFirst ? [legacy, direct] : [direct, legacy]
        let result = try await project([rows], members: Club.members, selected: Club.a)
        let expected: [String?] = legacyFirst ? [nil, "P000001"] : ["P000001", nil]
        #expect(result.all.map(\.profileKey) == expected)
        #expect(result.mine.map(\.fazitScore) == [5])
    }

    @Test func aNameMustBeUniqueInTheWholeFilmAndTheWholeRoster() async throws {
        let row = Club.row(51, nil, nil, name: " A\n", comment: "Alt")
        let duplicate = try await project([[row, row]], members: Club.members, selected: Club.a)
        #expect(duplicate.ambiguous)
        #expect(duplicate.mine.isEmpty)
        #expect(duplicate.all.compactMap(\.profileKey).isEmpty)
        #expect(duplicate.all.map(\.ratingKey) == ["R000001", "R000002"])
        let namesake = User(id: Club.b.id, name: "a")
        let ambiguous = try await project([[row]], members: [Club.a, namesake], selected: Club.a)
        #expect(ambiguous.ambiguous)
        #expect(ambiguous.mine.isEmpty)
        #expect(ambiguous.all.compactMap(\.profileKey).isEmpty)
    }

    @Test func removedOrConflictingProfilesCannotBorrowAMatchingNameOrRowID() async throws {
        let removed = User(id: Club.id(10), name: "A")
        let repeated = User(id: Club.c.id, name: "Z")
        let rows = [
            Club.row(51, removed, 10), Club.row(51, Club.c, 8),
            Club.row(51, nil, nil), Club.row(51, Club.b, 6, name: "A")
        ]
        let result = try await project([rows], members: Club.members + [repeated], selected: Club.a)
        #expect(result.all.map(\.profileKey) == [nil, nil, nil, "P000001"])
        #expect(result.all.map(\.fazitScore) == [10, 8, nil, 6])
        #expect(result.mine.isEmpty)
    }

    @Test func aSyntheticKeyRequiresBothMembershipAndUniqueLegacyEvidence() async throws {
        let id = StableID.deterministicUUID(forName: "A", groupId: Club.group)
        let migrated = User(id: id, name: "A")
        let stored = Club.row(51, migrated, 6)
        let unique = try await project([[stored]], members: [migrated], selected: migrated)
        #expect(unique.mine.map(\.profileKey) == ["P000001"])
        let differentName = Club.row(53, migrated, 6, name: "Vorname")
        let noNameProof = try await project([[differentName]], members: [migrated], selected: migrated)
        #expect(noNameProof.mine.isEmpty)
        #expect(noNameProof.all.compactMap(\.profileKey).isEmpty)
        let otherID = try await project([[stored]], members: [Club.a], selected: Club.a)
        #expect(otherID.mine.isEmpty)
        #expect(otherID.all.compactMap(\.profileKey).isEmpty)
        let renamed = User(id: id, name: "Geändert")
        let noProof = try await project([[stored]], members: [renamed], selected: renamed)
        #expect(noProof.mine.isEmpty)
        #expect(noProof.all.compactMap(\.profileKey).isEmpty)
        let legacy = Club.row(52, nil, nil, name: "a", comment: "Alt")
        let both = try await project([[stored, legacy]], members: [migrated], selected: migrated)
        #expect(both.ambiguous)
        #expect(both.mine.isEmpty)
        #expect(both.all.compactMap(\.profileKey).isEmpty)
    }

    @Test(arguments: [false, true])
    func syntheticLocalAndNamedGroupKeysUseTheirActualScope(local: Bool) async throws {
        let group: String? = local ? nil : "default"
        let key = GroupScopedStorage.syncGroupKey(for: group)
        let id = StableID.deterministicUUID(forName: "Alt", groupId: key)
        let renamed = User(id: id, name: "Neu")
        let row = Club.row(51, renamed, 8, name: "Alt")
        let result = try await project([[row]], members: [renamed], selected: renamed, group: group)
        #expect(result.all.compactMap(\.profileKey).isEmpty)
        #expect(result.mine.isEmpty)
    }

    @Test(arguments: [false, true])
    func canonicallyEqualNamesWithDifferentBytesCannotValidateEitherKey(reverse: Bool) async throws {
        let names = ["Zoë", "Zoe\u{308}"]
        let people = names.map { name in
            User(id: StableID.deterministicUUID(forName: name, groupId: Club.group), name: name)
        }
        try #require(people[0].id != people[1].id)
        let first = people[reverse ? 1 : 0]
        let last = people[reverse ? 0 : 1]
        let result = try await project([[Club.row(51, first, 5)], [Club.row(52, last, 8)]],
                                       members: [first, last], selected: last)
        #expect(result.all.compactMap(\.profileKey).isEmpty)
        #expect(result.mine.isEmpty)
        let originalBytes = [Data(first.name.utf8), Data(last.name.utf8)]
        let publishedBytes = result.all.compactMap(\.reviewerName).map { Data($0.utf8) }
        #expect(publishedBytes == originalBytes)
        let crossed = Club.row(53, last, 6, name: first.name)
        let mismatch = try await project([[crossed]], members: [first, last], selected: last)
        #expect(mismatch.ambiguous)
        #expect(mismatch.mine.isEmpty)
        #expect(mismatch.all.compactMap(\.profileKey).isEmpty)
    }
}
#endif
