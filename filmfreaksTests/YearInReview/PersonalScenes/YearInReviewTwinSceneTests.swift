import Foundation
import Testing
@testable import filmfreaks

struct YearInReviewTwinSceneTests {
    private typealias Club = YearInReviewHistory
    private typealias Fixture = YearInReviewPersonalSceneFixture

    @Test func zeroIsAPerfectDistanceButNeverAQuestionAndTwoFilmsDoNotQualify() async throws {
        var movies: [Movie] = []
        for key in UInt8(30)..<33 {
            let rows = [Club.row(80, Club.a, 7), Club.row(81, Club.b, 7)]
            movies.append(Club.film(key, "Gleich", Club.now, rows))
        }
        let short = try await Fixture(Array(movies.prefix(2)))
        #expect(short.scenes.twins.isEmpty && short.scenes.twinCount == 0)
        let full = try await Fixture(movies)
        #expect(full.scenes.twinCount == 1 && full.scenes.gapCount == 0)
        #expect(full.scenes.choices(solutionIndex: 1).isEmpty)
        let peer = try #require(full.scenes.twins.first)
        #expect(peer.peer.sharedFilmCount == 3 && peer.peer.averageDifference == 0)
    }

    @Test func aRoundedOnePointFourCannotAdmitAPeerOverTheLimit() async throws {
        // 40 distances of two and 60 of one, then add 1/21 to the final distance.
        var films: [Movie] = []
        for index in 0..<100 {
            let rows = [Club.row(80, Club.a, index < 40 ? 10 : 9), Club.row(81, Club.b, 8)]
            films.append(Club.film(UInt8(30 + index), "Film \(index)", Club.now, rows))
        }
        let exact = try await Fixture(films)
        let twin = try #require(exact.scenes.twins.first)
        #expect(twin.peer.sharedFilmCount == 100 && twin.peer.averageDifference == 1.4)
        let criteria: [RatingCriterion: Int] = [
            .music: 2, .action: 2, .suspense: 3, .emotion: 3, .humor: 3, .ambition: 3, .erotic: 3
        ]
        films[99].ratings[0] = Club.row(80, Club.a, nil, criteria: criteria)
        let above = try await Fixture(films)
        #expect(YearInReviewViewText.number(1.4 + 1.0 / 2100.0) == "1,4")
        #expect(above.snapshot.report.eligiblePeerCount == 1)
        #expect(above.scenes.twinCount == 0 && above.scenes.visible(in: .twin) == nil)
    }

    @Test func tiedNamesakesStayNeutralAndOnlyCleanPersonalNamesCanAppear() async throws {
        let b = User(id: Club.b.id, name: "Alex")
        let c = User(id: Club.c.id, name: " Alex ")
        let d = User(id: Club.id(6), name: "  Chris  ")
        let others = [b, c, d, User(id: Club.id(7), name: "Dani")]
        var movies: [Movie] = []
        for key in UInt8(30)..<35 {
            var rows = [Club.row(80, Club.a, 6)]
            for (position, member) in others.enumerated() {
                rows.append(Club.row(UInt8(90 + position), member, 7))
            }
            movies.append(Club.film(key, "Film \(key)", Club.now, rows))
        }
        let fixture = try await Fixture(movies, members: others + [Club.a])
        let scenes = fixture.scenes
        #expect(scenes.twinCount == 4 && scenes.twins.count == 3)
        #expect(scenes.twins.map(\.name) == [nil, nil, "Chris"])
        #expect(scenes.twins.map(\.peer) == fixture.snapshot.report.mostSimilar.examples)
        #expect(scenes.gapCount == 5 && scenes.gaps.count == 3)
        #expect(scenes.awardCount == 5 && scenes.awards.count == 3)
        #expect(scenes.gaps.map(\.gap) == fixture.snapshot.report.largestGap.examples)
        #expect(scenes.awards.map(\.score) == fixture.snapshot.report.bestRated.examples)
    }

    @Test func onePlayableExampleCanLeadATieWithoutReplacingTheOtherEvidence() async throws {
        let first = Club.film(30, "Kriterien", Club.now, [
            Club.row(80, Club.a, nil, criteria: [.music: 3]), Club.row(81, Club.b, 9)
        ])
        let next = Club.film(31, "Fazit", Club.now, [Club.row(82, Club.a, 6), Club.row(83, Club.b, 7)])
        let fixture = try await Fixture([first, next])
        let reordered = try await Fixture([next, first])
        let scenes = fixture.scenes
        #expect(scenes == reordered.scenes)
        #expect(scenes.gapCount == 2 && scenes.gaps.map(\.film.id) == [next.id, first.id])
        #expect(scenes.gaps.map(\.gap.difference) == [-1, 1])
        #expect(scenes.gaps.map(\.source) == [.fazit, .criteria])
        let choices = scenes.choices(solutionIndex: 2)
        #expect(choices.count == 3 && choices.last == 6)
    }
}
