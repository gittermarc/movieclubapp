import Foundation
import Testing
@testable import filmfreaks

struct YearInReviewOwnershipTests {
    private typealias Club = YearInReviewHistory

    @Test func realUUIDWinsAfterRenameAndFormerMembersCannotDonateScores() throws {
        let old = Club.row(80, Club.a, 6, name: "Alter Name", criteria: [.music: 3])
        let legacy = Club.row(81, nil, 9, name: " a ", updated: Club.now)
        let removed = Club.row(82, Club.c, 10, name: "B")
        let sameName = Club.row(83, User(id: Club.id(99), name: "A"), 2)
        let first = Club.film(30, "Mit UUID", Club.now, [old, legacy, removed, sameName])
        let other = Club.film(31, "Entfernt", Club.now, [removed, sameName])
        let index = try Club.source([first, other], members: [Club.a, Club.b]).index(calendar: Club.calendar)
        let film = try #require(index.films[first.id])
        #expect(film.contributions.count == 1)
        #expect(film.contributions[Club.a.id]?.ownership == .reviewerID)
        #expect(film.contributions[Club.a.id]?.source == .fazit)
        #expect(film.contributions[Club.a.id]?.value == 6)
        #expect(index.films[other.id]?.contributions.isEmpty == true)
        #expect(index.years[2026]?.byMember == [Club.a.id: [first.id]])
    }

    @Test func bothLegacyBucketsMustBeUniqueBeforeLookingAtOneProfile() throws {
        let legacy = Club.row(80, nil, 7, name: " a\n")
        let same = Club.row(81, nil, 6, name: "A")
        let first = Club.film(30, "Eindeutig", Club.now, [legacy])
        let second = Club.film(31, "Zweifach", Club.now, [legacy, same])
        let third = Club.film(32, "UUID", Club.now, [Club.row(82, Club.a, 8)])
        let movies = [first, second, third]
        let unique = try Club.source(movies).index(calendar: Club.calendar)
        #expect(unique.films[first.id]?.contributions[Club.a.id]?.ownership == .uniqueLegacyName)
        #expect(unique.films[second.id]?.contributions.isEmpty == true)
        let namesake = User(id: Club.id(6), name: " a ")
        let ambiguous = try Club.source(movies, members: [Club.a, namesake]).index(calendar: Club.calendar)
        #expect(ambiguous.years[2026]?.byMember == [Club.a.id: [third.id]])
        #expect(ambiguous.films[first.id]?.contributions.isEmpty == true)
        let duplicate = User(id: Club.a.id, name: "Anderer Name")
        let repeated = try Club.source(movies, members: [Club.a, duplicate])
        let index = repeated.index(calendar: Club.calendar)
        #expect(repeated.memberDisplayNames.isEmpty)
        #expect(index.memberIDs.isEmpty)
        #expect(index.films.count == 3)
        #expect(index.films.values.allSatisfy { $0.contributions.isEmpty })
    }

    @Test func aSyntheticCloudKeyCanOnlyPassTheUniqueLegacyCheck() throws {
        let key = StableID.deterministicUUID(forName: "A", groupId: Club.group)
        let migrated = User(id: key, name: "A")
        let movie = Club.film(30, "Migration", Club.now, [Club.row(80, migrated, 6)])
        let unique = try Club.source([movie], members: [migrated]).index(calendar: Club.calendar)
        #expect(unique.films[movie.id]?.contributions[key]?.ownership == .uniqueLegacyName)
        for roster in [[Club.a], [Club.a, migrated], [User(id: key, name: "Umbenannt")]] {
            let index = try Club.source([movie], members: roster).index(calendar: Club.calendar)
            #expect(index.films[movie.id]?.contributions.isEmpty == true)
        }
    }

    @Test func theWinningRowIsSelectedBeforeLookingForNumbers() throws {
        let undated = Club.row(80, Club.a, 8)
        let empty = Club.row(81, Club.a, nil, criteria: [.action: 0], comment: "Text")
        let first = Club.row(82, Club.a, 6, updated: Club.instant("2026-02-01T10:00:00Z"))
        let equal = Club.row(83, Club.a, 4, updated: first.updatedAt)
        let last = Club.row(84, Club.a, nil, comment: "Aktueller Text", updated: Club.now)
        let cases: [([Rating], Double?)] = [
            ([undated, empty], nil), ([empty, undated], 8),
            ([first, undated], 6), ([undated, first], 6),
            ([first, equal], 4), ([equal, first], 6),
            ([first, last], nil), ([last, first], nil)
        ]
        for (rows, expected) in cases {
            let film = Club.film(30, "Reihenfolge", Club.now, rows)
            let index = try Club.source([film]).index(calendar: Club.calendar)
            let winner = try #require(index.films[film.id]?.contributions[Club.a.id])
            #expect(winner.value == expected)
            #expect(winner.ownership == .reviewerID)
            #expect(index.years[2026]?.byMember[Club.a.id] == [film.id])
        }
    }
}
