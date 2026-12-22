import Foundation
import Testing
@testable import filmfreaks

/// Separate from the history shared with the old UI and performance tests.
struct YearInReviewCreditFixture {
    private typealias Club = YearInReviewHistory
    let index: YearInReviewIndex
    let result: YearInReviewPersonalResult

    static var movies: [Movie] {
        var movies = Club.watched
        let liv = CastMember(personId: 66_001, name: "Liv Berg")
        let jonas = CastMember(personId: 66_002, name: "Jonas Bell")
        let ada = CastMember(personId: 66_003, name: "Ada Winter")
        let ensemble = (1..<6).map { CastMember(personId: $0, name: "Gast \($0)") }
        movies[0].cast = ensemble + [CastMember(personId: liv.personId, name: "Liv Alt"), jonas]
        movies[1].cast = [jonas]
        movies[1].directors = [ada]
        movies[2].cast = [jonas, liv]
        movies[3].cast = [liv, liv]
        movies[3].directors = [ada]
        return movies
    }

    init(_ movies: [Movie] = YearInReviewCreditFixture.movies,
         member: User = YearInReviewHistory.a, year: Int = 2026) async throws {
        let source = try Club.source(movies)
        let data = source.index(calendar: Club.calendar)
        let job = YearInReviewPersonalJob(
            index: data, directory: source.directory, year: year, memberID: member.id,
            activationID: Club.id(8), generation: Club.id(9), work: .local
        )
        let built = await job.runWithCalendar()
        index = data
        result = try #require(built)
    }
}
