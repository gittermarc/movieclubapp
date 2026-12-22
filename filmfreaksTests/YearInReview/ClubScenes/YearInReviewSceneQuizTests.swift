import Foundation
import Testing
@testable import filmfreaks

struct YearInReviewSceneQuizTests {
    private typealias Club = YearInReviewHistory
    private typealias Fixture = YearInReviewClubSceneFixture

    @Test(arguments: [0, 1, 2])
    func allThreeAnswerPositionsAreStableWithoutAnyImage(position: Int) throws {
        let data = try Fixture().scenes
        let reversed = try Fixture(Array(Club.watched.reversed())).scenes
        let choices = data.choices(solutionIndex: position)
        try #require(choices.count == 3)
        #expect(choices[position].title == "Hafen")
        #expect(Set(choices.map(\.title)) == Set(["Brücke", "Hafen", "Flut"]))
        #expect(choices == data.choices(solutionIndex: position))
        #expect(choices == reversed.choices(solutionIndex: position))
        #expect(data.choices(solutionIndex: -1).isEmpty)
        #expect(data.choices(solutionIndex: 3).isEmpty)
    }

    @Test func namesThatCannotBeToldApartOrHaveNoSpokenTitleSuppressTheQuestionOnly() throws {
        for title in [" HÁ-FEN ", " h a\nfen ", "BRUCKE", " ", "Film ohne Titel", "?!"] {
            var rows = Club.watched
            rows[2].title = title
            let scenes = try Fixture(rows).scenes
            #expect(scenes.disputes.first?.film.title == "Hafen")
            #expect(scenes.choices(solutionIndex: 1).isEmpty)
        }
        var rows = Club.watched
        rows[1].title = "\n"
        let anonymous = try Fixture(rows).scenes
        #expect(anonymous.disputes.first?.film.title == "Film ohne Titel")
        #expect(anonymous.choices(solutionIndex: 1).isEmpty)
    }

    @Test func sharedPublicArtworkOrMovieIdentityRejectsAnAmbiguousTriple() throws {
        var samePoster = Club.watched
        samePoster[0].posterPath = "/shared.jpg"
        samePoster[1].posterPath = "shared.jpg"
        let image = try Fixture(samePoster).scenes
        #expect(image.choices(solutionIndex: 2).isEmpty && image.disputeCount == 1)
        var sameFilm = Club.watched
        sameFilm[0].tmdbId = 303
        sameFilm[2].tmdbId = 303
        let identity = try Fixture(sameFilm).scenes
        #expect(identity.choices(solutionIndex: 0).isEmpty && identity.awardCount == 1)
        sameFilm[0].tmdbId = 0
        sameFilm[2].tmdbId = 0
        let unknown = try Fixture(sameFilm).scenes
        #expect(unknown.choices(solutionIndex: 0).count == 3)
    }

    @Test func aBlockedFirstAlternativeDoesNotHideAUsablePairFartherOn() throws {
        var rows = Club.watched
        rows[0].posterPath = "/common.jpg"
        rows[0].tmdbId = 300
        rows[2].posterPath = "/common.jpg"
        rows[2].tmdbId = 301
        var extra = Club.film(30, "Leuchtturm", Club.now, [Club.row(90, Club.a, 7), Club.row(91, Club.b, 7)])
        extra.posterPath = "/elsewhere.jpg"
        extra.tmdbId = 300
        let scenes = try Fixture(rows + [extra]).scenes
        let options = scenes.choices(solutionIndex: 0)
        #expect(options.map(\.title) == ["Hafen", "Flut", "Leuchtturm"])
    }

    @Test func aReplacementWithTheSameLabelAsAnotherAlternativeCanHaveUsableArtwork() throws {
        var rows = Club.watched
        rows[0].posterPath = "/same.jpg"
        rows[2].posterPath = "/same.jpg"
        var extra = Club.film(30, "Flut", Club.now, [Club.row(90, Club.a, 7), Club.row(91, Club.b, 7)])
        extra.posterPath = "/second.jpg"
        let scenes = try Fixture(rows + [extra]).scenes
        let options = scenes.choices(solutionIndex: 2)
        #expect(options.map(\.id) == [Club.id(11), extra.id, Club.id(12)])
    }

    @Test func textFutureUndatedOtherGroupAndPriorYearCannotFillAnEmptySlot() throws {
        let ratings = [Club.row(80, Club.a, 8), Club.row(81, Club.b, 9)]
        let future = Club.film(30, "Morgen", Club.instant("2026-10-01T10:00:00Z"), ratings)
        let undated = Club.film(31, "Ohne Datum", nil, ratings)
        var other = Club.film(32, "Fremd", Club.now, ratings)
        other.groupId = "other"
        let rows = Club.watched.filter { $0.id != Club.id(13) }
        let result = try Fixture(rows + [future, undated, other])
        #expect(result.report.comparableFilmCount == 2)
        #expect(result.scenes.disputes.first?.film.title == "Hafen")
        #expect(result.scenes.choices(solutionIndex: 0).isEmpty)
    }
}
