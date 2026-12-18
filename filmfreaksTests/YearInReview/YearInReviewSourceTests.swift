import Foundation
import Testing
@testable import filmfreaks

struct YearInReviewSourceTests {
    private typealias Club = YearInReviewHistory

    @Test func aClubWithoutMembersStillHasWatchedFilms() throws {
        let empty = try Club.source([], members: []).index(calendar: Club.calendar)
        #expect(empty.availableYears == [2026])
        #expect(empty.films.isEmpty)
        let noRoster = try Club.source(members: []).index(calendar: Club.calendar)
        #expect(noRoster.memberIDs.isEmpty)
        #expect(noRoster.films.count == 10)
        #expect(noRoster.undatedFilmIDs == [Club.id(16)])
        #expect(noRoster.films.values.allSatisfy { $0.contributions.isEmpty })
        let year = try #require(noRoster.years[2026])
        #expect(year.filmIDs.count == 5)
        #expect(year.byMember.isEmpty)
        #expect(year.byMonth[8] == [Club.id(15)])
    }

    @Test func localAndNamedDefaultGroupsAreDistinctInBothDirections() throws {
        var historical = Club.film(30, "Ohne Gruppe", Club.now)
        historical.groupId = nil
        var named = Club.film(31, "Mit Gruppe", Club.now)
        named.groupId = "default"
        let local = try Club.source([historical, named], groupID: nil).index(calendar: Club.calendar)
        #expect(Set(local.films.keys) == [historical.id])
        let group = try Club.source([historical, named], groupID: "default").index(calendar: Club.calendar)
        #expect(Set(group.films.keys) == [historical.id, named.id])
        for (scope, other) in [(local.scope, named.groupId), (group.scope, historical.groupId)] {
            let denied = YearInReviewSource(
                scope: scope, memberGroupID: other, libraryRevision: 7,
                watched: [historical], backlog: [], members: []
            )
            #expect(denied == nil)
        }

        let uuid = Club.id(170).uuidString
        var matching = named
        matching.groupId = uuid.lowercased()
        let canonical = try Club.source([matching], groupID: " \(uuid) ").index(calendar: Club.calendar)
        #expect(canonical.films[matching.id] != nil)
    }

    @Test func evenHiddenOrThirdOccurrencesInvalidateTheEntireLocalID() throws {
        let dated = Club.film(30, "Mehrfach", Club.now, [Club.row(90, Club.a, 9)])
        var foreign = Club.film(30, "Fremd", nil)
        foreign.groupId = "outside"
        let repeated = Club.film(31, "Dreifach", Club.now)
        let clash = Club.film(32, "Backlog", Club.now)
        let otherYear = Club.film(33, "Zwei Jahre", Club.now)
        let later = Club.film(33, "Zukunft", Club.instant("2027-01-01T00:00:00Z"))
        var onlyForeign = Club.film(34, "Andere Gruppe", Club.now)
        onlyForeign.groupId = "outside"
        var first = Club.film(35, "Gleicher Titel", Club.now)
        first.tmdbId = 200
        var second = first
        second.id = Club.id(36)
        let movies = [dated, foreign, repeated, clash, first, second, repeated,
                      otherYear, later, repeated, onlyForeign]
        var duplicate = clash
        duplicate.groupId = "outside"
        for list in [movies, Array(movies.reversed())] {
            let index = try Club.source(list, backlog: [duplicate]).index(calendar: Club.calendar)
            #expect(Set(index.films.keys) == [first.id, second.id])
            #expect(index.years[2026]?.filmIDs == [first.id, second.id])
            #expect(index.undatedFilmIDs.isEmpty)
            #expect(index.futureFilmIDs.isEmpty)
        }
    }

    @Test func onlyTheReducedLocalFactsReachTheIndex() async throws {
        let baseline = try Club.source().index(calendar: Club.calendar)
        var altered = Club.watched
        for i in altered.indices {
            altered[i].watchedLocation = "Ort"
            altered[i].posterPath = "/test"
            altered[i].suggestedBy = "Vorschlag"
            altered[i].tmdbRating = 9.5
            altered[i].addedAt = Club.now
            altered[i].year = "2040"
            for j in altered[i].ratings.indices {
                altered[i].ratings[j].comment = "10 von 10"
            }
        }
        let roster = Club.members.map { User(id: $0.id, name: "Aktuell \($0.name)") }
        let source = try Club.source(Array(altered.reversed()), members: roster)
        let calendar = Club.calendar
        let result = await Task.detached { source.index(calendar: calendar) }.value
        #expect(result == baseline)
        #expect(source.memberDisplayNames[Club.a.id] == "Aktuell A")
    }

    @Test func genreFallbackAndAllValidLocalCreditsKeepRolesAndIDsSeparate() throws {
        var first = Club.film(30, "Besetzung", Club.now, genre: "Thriller")
        first.genreIds = [-1, 0, 999, 999]
        first.cast = [-4, 0, 1, 1, 2, 3, 4, 5, 6].map { CastMember(personId: $0, name: " Kim ") }
        first.directors = [CastMember(personId: 1, name: "Regie"), CastMember(personId: 2, name: " \n")]
        var other = Club.film(31, "Genres", Club.now)
        other.genreIds = [0, -2]
        other.genres = [" Drama ", "THRILLER", "Thriller", "Actionfilm"]
        let index = try Club.source([first, other]).index(calendar: Club.calendar)
        let film = try #require(index.films[first.id])
        #expect(film.genreIDs == [999])
        #expect(film.directors == [1: "Regie"])
        #expect(Set(film.cast.keys) == [1, 2, 3, 4, 5, 6])
        #expect(film.cast[6] == "Kim")
        #expect(index.films[other.id]?.genreIDs == [18, 53])
    }
}
