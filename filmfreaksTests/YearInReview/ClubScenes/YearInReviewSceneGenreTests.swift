import Foundation
import Testing
@testable import filmfreaks

struct YearInReviewSceneGenreTests {
    private typealias Club = YearInReviewHistory
    private typealias Fixture = YearInReviewClubSceneFixture

    @Test func theLeadingGenreIsNotTheFirstIDAndUsesOnlyMatchingFilms() throws {
        let fixture = try Fixture()
        let scenes = fixture.scenes
        #expect(fixture.report.genres.frequencies.map(\.id) == [18, 53])
        #expect(fixture.report.genres.filmCount == 5 && scenes.coveredFilmCount == 4)
        #expect(scenes.genreCount == 1 && scenes.genres.count == 1)
        let thriller = try #require(scenes.genres.first)
        #expect(thriller.id == 53 && thriller.name == "Thriller" && thriller.filmCount == 3)
        #expect(thriller.films.map(\.title) == ["Brücke", "Hafen", "Nebel"])
    }

    @Test func aPositiveForeignIDPreventsInferringAGenreFromTheName() throws {
        var film = Club.film(30, "Unbekannt", Club.now, genre: "Thriller")
        film.genreIds = [900_001, 900_001]
        let fixture = try Fixture([film])
        #expect(fixture.report.genres.mostFrequent.reason == .noKnownGenres)
        #expect(fixture.scenes.coveredFilmCount == 0)
        #expect(fixture.scenes.genreCount == 0 && fixture.scenes.genres.isEmpty)
    }

    @Test func multipleKnownGenresReuseOneFilmWhileCoverageIncreasesOnlyOnce() throws {
        var film = Club.film(30, "Mehrfach", Club.now)
        film.genreIds = [53, 18, 53, 18, 28, 12, 900_001]
        let scenes = try Fixture([film]).scenes
        #expect(scenes.genres.map(\.id) == [12, 18, 28])
        #expect(scenes.genreCount == 4 && scenes.coveredFilmCount == 1)
        for example in scenes.genres {
            #expect(example.filmCount == 1)
            #expect(example.films.map(\.id) == [film.id])
        }
    }

    @Test func everyExampleGetsAMotifBeforeFiveDifferentPosterSlotsAreFilled() throws {
        let names = ["Thriller", "Action", "Drama"]
        let films = (0..<9).map { offset in
            Club.film(UInt8(30 + offset), "Film \(offset)", Club.now, genre: names[offset / 3])
        }
        let fixture = try Fixture(films)
        let scenes = fixture.scenes
        #expect(scenes.genreCount == 3 && scenes.coveredFilmCount == 9)
        #expect(scenes.genres.map(\.filmCount) == [3, 3, 3])
        let ids = scenes.genres.flatMap { $0.films.map(\.id) }
        #expect(Set(ids).count == 5)
        for group in scenes.genres {
            #expect(!group.films.isEmpty && group.films.count <= 3)
            for motif in group.films {
                let film = try #require(fixture.index.films[motif.id])
                #expect(film.genreIDs.contains(group.id))
            }
        }
    }
}
