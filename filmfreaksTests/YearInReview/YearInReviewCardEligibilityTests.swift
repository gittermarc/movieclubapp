import Foundation
import Testing
@testable import filmfreaks

struct YearInReviewCardEligibilityTests {
    private typealias History = YearInReviewHistory
    private typealias Fixture = YearInReviewCardFixture
    private typealias Projector = YearInReviewCardProjector

    @Test func noYearFilmOrNoPersonalContributionProducesNoCard() throws {
        let empty = try Fixture([])
        #expect(Projector.editor(club: empty.club) == nil)
        let past = try Fixture(year: 2025)
        let c = try past.personal(History.c)
        #expect(c.report.filmCount == 0)
        #expect(Projector.editor(club: past.club, personal: c) == nil)

        let film = History.film(30, "Ohne Bewertung", History.now)
        let unstaffed = try Fixture([film], members: [])
        let club = try unstaffed.clubEditor()
        #expect(club.content.filmCount == 1)
        #expect(club.content.highlights == [.month(number: 9, filmCount: 1)])
        #expect(!club.isAvailable(.title))
        #expect(!club.isAvailable(.average))
    }

    @Test func textCountsAsActivityButCannotSupplyANoteOrTitle() throws {
        var film = History.film(30, "Verborgen", History.now, [
            History.row(80, History.a, nil, comment: "PRIVATE-TEXT")
        ], genre: "Thriller")
        // A plausible name must not override an unknown positive ID.
        film.genreIds = [99999]
        let fixture = try Fixture([film])
        let club = try fixture.clubEditor()
        let mine = try fixture.ownEditor()
        for var editor in [club, mine] {
            #expect(editor.content.filmCount == 1)
            #expect(editor.titleCandidate == nil)
            let initial = editor.content
            for option in [YearInReviewCardOption.genre, .title, .average] {
                #expect(!editor.isAvailable(option))
                editor.set(option, enabled: true)
                #expect(!editor.isSelected(option))
                #expect(editor.content == initial)
            }
        }
        let expected = ["The Movie Club", "Mein Jahr 2026", "Stand 30. September 2026",
                        "Filme mit meinem Beitrag · 1", "Stärkster Monat · September mit 1 Film"]
        #expect(YearInReviewCardText.lines(for: mine.content) == expected)
    }

    @Test func threeScoredFilmsWithOneOrTwoNumericProfilesAreEnoughOnlyForPersonalAverage() throws {
        for members in [[History.a], [History.a, History.b]] {
            let fixture = try Fixture(members: members)
            let report = fixture.club.report
            #expect(report.numericFilmCount == 3)
            #expect(report.numericMemberCount == members.count)
            var club = try fixture.clubEditor()
            #expect(!club.isAvailable(.average))
            club.set(.average, enabled: true)
            #expect(!club.isSelected(.average))
            var mine = try fixture.ownEditor()
            mine.set(.average, enabled: true)
            #expect(mine.isSelected(.average))
            #expect(mine.content.highlights.last == .average(value: 23.0 / 3.0, numericCount: 3, filmCount: 3))
        }
    }

    @Test func thirdProfileWithTextOrASupersededScoreCannotUnlockTheClubMean() throws {
        let a = History.a
        let b = History.b
        let c = History.c
        let films = [
            History.film(30, "Eins", History.now, [
                History.row(80, a, 8), History.row(81, b, 7), History.row(82, c, 9),
                History.row(83, c, nil, comment: "Nur Text", updated: History.now)
            ]),
            History.film(31, "Zwei", History.now, [History.row(84, a, 6), History.row(85, b, 8)]),
            History.film(32, "Drei", History.now, [History.row(86, a, 7)]),
            History.film(33, "Anderes Jahr", History.instant("2025-03-01T10:00:00Z"), [History.row(87, c, 9)])
        ]
        let fixture = try Fixture(films)
        #expect(fixture.club.report.totals.activeMemberCount == 3)
        #expect(fixture.club.report.numericMemberCount == 2)
        #expect(fixture.club.report.numericFilmCount == 3)
        let club = try fixture.clubEditor()
        #expect(!club.isAvailable(.average))
    }

    @Test func threeProfilesOnOneMovieSupplyAClubTitleButNoAverageOrPersonalTitle() throws {
        let films = [
            History.film(30, "Spitze", History.now, [
                History.row(80, History.a, 9), History.row(81, History.b, 8), History.row(82, History.c, 7)
            ]),
            History.film(31, "Text", History.now, [History.row(83, History.a, nil, comment: "Text")]),
            History.film(32, "Leer", History.now)
        ]
        let fixture = try Fixture(films)
        #expect(fixture.club.report.numericMemberCount == 3)
        #expect(fixture.club.report.numericFilmCount == 1)
        let club = try fixture.clubEditor()
        #expect(!club.isAvailable(.average))
        #expect(club.titleCandidate == "Spitze")
        let mine = try fixture.ownEditor()
        #expect(!mine.isAvailable(.average))
        #expect(!mine.isAvailable(.title))
        #expect(mine.titleCandidate == nil)

        var two = films
        two[2].ratings = [History.row(84, History.c, 10)]
        let short = try Fixture(two)
        #expect(short.club.report.numericMemberCount == 3)
        #expect(short.club.report.numericFilmCount == 2)
        let stillUnavailable = try short.clubEditor()
        #expect(!stillUnavailable.isAvailable(.average))
    }

    @Test func threeDifferentNumericProfilesAcrossThreeMoviesNeedNoSharedRating() throws {
        let films = [
            History.film(30, "Eins", History.now, [History.row(80, History.a, 9)]),
            History.film(31, "Zwei", History.now, [History.row(81, History.b, 7)]),
            History.film(32, "Drei", History.now, [History.row(82, History.c, 8)])
        ]
        let namesakes = History.members.map { User(id: $0.id, name: "Gleich") }
        let fixture = try Fixture(films, members: namesakes)
        var editor = try fixture.clubEditor()
        #expect(editor.isAvailable(.average))
        #expect(!editor.isAvailable(.title))
        editor.set(.average, enabled: true)
        #expect(editor.content.highlights.last == .average(value: 8, numericCount: 3, filmCount: 3))
    }

    @Test func fourWayTiesGiveNoArbitraryMonthGenreOrWinningTitle() throws {
        let labels = ["Drama", "Thriller", "Action", "Abenteuer"]
        let films = labels.enumerated().map { index, genre in
            let key = UInt8(index)
            let date = History.instant("2026-0\(index + 1)-12T12:00:00Z")
            return History.film(30 + key, "Gleicher Titel", date,
                                [History.row(80 + key, History.a, 7), History.row(90 + key, History.b, 9)],
                                genre: genre)
        }
        let fixture = try Fixture(films)
        #expect(fixture.club.report.bestRated.count == 4)
        #expect(fixture.club.report.bestRated.examples.count == 3)
        let club = try fixture.clubEditor()
        let mine = try fixture.ownEditor()
        for var editor in [club, mine] {
            #expect(editor.titleCandidate == nil)
            for option in [YearInReviewCardOption.month, .genre, .title] {
                #expect(!editor.isAvailable(option))
                editor.set(option, enabled: true)
            }
            #expect(editor.content.highlights.isEmpty)
        }
    }

    @Test func reportsFromDifferentYearsOrGroupsCannotBeCombined() throws {
        let fixture = try Fixture()
        let earlier = try Fixture(year: 2025).personal()
        #expect(Projector.editor(club: fixture.club, personal: earlier) == nil)
        var otherFilm = History.film(33, "Fremder Titel", History.now, [History.row(87, History.a, 7)])
        otherFilm.groupId = "other"
        let other = try Fixture([otherFilm], group: "other").personal()
        #expect(Projector.editor(club: fixture.club, personal: other) == nil)
    }
}
