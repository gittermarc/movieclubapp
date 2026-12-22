#if DEBUG && targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

@MainActor
extension YearInReviewModelSetup {
    func prepareCredits(_ films: [Movie] = YearInReviewCreditFixture.movies) {
        users.selectedUser = YearInReviewHistory.a
        let group = movies.currentGroupId
        movies.movies = films.map { item in
            var copy = item
            copy.groupId = group
            return copy
        }
    }

    /// Four equal IDs in one role, seven dated text contributions, three
    /// poster pages. Exercise coinciding names and a long film title.
    static func longCreditYear() -> [Movie] {
        let ids = [61, 62, 63, 64]
        let people = ids.map { id in
            CastMember(personId: id, name: id < 63 ? "Alex von der anderen Seite der Welt" : "Person \(id)")
        }
        let day = YearInReviewHistory.instant("2026-03-03T10:00:00Z")
        var films: [Movie] = []
        for n in 0..<7 {
            let row = YearInReviewHistory.row(UInt8(80 + n), YearInReviewHistory.a, nil, comment: "Gesehen")
            let title = n == 0 ? "Die letzte Vorstellung vor dem Morgengrauen am Atlantik" : "Film \(n)"
            var film = YearInReviewHistory.film(UInt8(40 + n), title, day, [row])
            film.cast = people
            films.append(film)
        }
        return Array(films.reversed())
    }
}

@MainActor
extension YearInReviewModel {
    func beginCredits() async throws -> YearInReviewStoryPage {
        _ = try await openPersonalYear()
        startStory(generation: generation)
        let opening = try #require(storyPage)
        try #require(opening.scene == .opening && opening.reel.credits == nil)
        sendStory(.jump(.credits), token: opening.token)
        let page = try #require(storyPage)
        try #require(page.perspective == .personal && page.scene == .credits)
        try #require(page.reel.credits != nil && page.club == nil && page.personal == nil)
        return page
    }
}
#endif
