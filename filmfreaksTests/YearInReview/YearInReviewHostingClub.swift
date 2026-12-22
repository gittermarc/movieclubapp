#if DEBUG && targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

@MainActor
extension YearInReviewHostingStory {
    private typealias History = YearInReviewHistory

    /// A long correct answer, one short distractor and a second long title
    /// that also wins the award. There are no known genres in this year.
    func checkQuizLayouts() async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        setup.users.selectedUser = History.a
        let date = History.instant("2026-03-01T12:00:00Z")
        var films = [
            History.film(31, "Morgen", date, [
                History.row(71, History.a, 7), History.row(72, History.b, 7)
            ]),
            History.film(32, "Die letzte Vorstellung vor dem nächsten Morgengrauen am Atlantik", date, [
                History.row(73, History.a, 6), History.row(74, History.b, 8), History.row(75, History.c, 10)
            ]),
            History.film(33, "Die langen Sommernächte von Reykjavík", date, [
                History.row(76, History.a, 9), History.row(77, History.b, 9), History.row(78, History.c, 9)
            ])
        ]
        for index in films.indices {
            films[index].groupId = setup.movies.currentGroupId
            films[index].genreIds = [99999]
            films[index].posterPath = "/test-\(index).png"
        }
        setup.movies.movies = films
        let model = setup.owner()
        defer { model.close() }
        model.start()
        let club = try await model.finishedSnapshot()
        try #require(club.report.genres.coveredFilmCount == 0)
        model.startStory(generation: model.generation)
        let opening = try #require(model.storyPage)
        try #require(opening.scenes == [.opening, .calendar, .quiz, .award, .finale])
        let paths: [(UUID?, Bool?)] = [(History.id(31), false), (History.id(32), true), (nil, nil)]
        for (index, path) in paths.enumerated() {
            let start = try #require(model.storyPage)
            try #require(start.scene == .opening)
            model.sendStory(.jump(.quiz), token: start.token)
            let question = try #require(model.storyPage)
            try #require(question.quiz?.revealed == false)
            if index == 0 {
                try await checkScene(question, model: model, moment: .question, probe: .available)
            }
            model.sendStory(.answerQuiz(path.0, token: question.reel.token), token: question.token)
            let result = try #require(model.storyPage)
            try #require(result.quiz?.correct == path.1)
            try #require(result.reel.films.map(\.id) == [History.id(32)])
            try await checkScene(result, model: model, moment: .answer(1), probe: index == 0 ? .failed : nil)
            model.sendStory(index + 1 == paths.count ? .next : .restart, token: result.token)
        }
        let award = try #require(model.storyPage)
        try #require(award.reel.films.map(\.id) == [History.id(33)])
        try await checkScene(award, model: model, moment: .award(1), probe: .loading)
    }

    /// Four equal leaders with two genres per film. A direct reveal has
    /// three equal examples and no quiz buttons. All headings retain the tie.
    func checkTiedExamples() async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        setup.users.selectedUser = nil
        let titles = ["Die Stadt zwischen den beiden Flüssen", "Über den Dächern", "Küste", "Schnee"]
        let genres = [[99, 10749], [99, 10752], [878, 10749], [878, 10752]]
        let date = History.instant("2026-04-04T12:00:00Z")
        var films: [Movie] = []
        for (index, title) in titles.enumerated() {
            let first = UInt8(90 + index * 2)
            var film = History.film(UInt8(41 + index), title, date, [
                History.row(first, History.a, 6), History.row(first + 1, History.b, 8)
            ])
            film.groupId = setup.movies.currentGroupId
            film.genreIds = genres[index]
            films.append(film)
        }
        setup.movies.movies = films
        let model = setup.owner()
        defer { model.close() }
        model.start()
        let report = try await model.finishedSnapshot().report
        try #require(report.bestRated.count == 4 && report.mostDivisive.count == 4)
        try #require(report.genres.mostFrequent.count == 4 && report.genres.coveredFilmCount == 4)
        model.startStory(generation: model.generation)
        let opening = try #require(model.storyPage)
        try #require(opening.scenes == [.opening, .calendar, .quiz, .genres, .award, .finale])
        model.sendStory(.jump(.quiz), token: opening.token)
        for moment in [YearInReviewHostingMoment.answer(4), .genres(4), .award(4)] {
            let page = try #require(model.storyPage)
            try #require(!page.canChangePerspective)
            try await checkScene(page, model: model, moment: moment)
            model.sendStory(.next, token: page.token)
        }
        #expect(model.storyPage?.scene == .finale)
    }
}
#endif
