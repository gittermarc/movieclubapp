#if targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

extension CollectionExportCSVParityTests {
    @Test(arguments: [CollectionExportCSVSeparator.comma, .semicolon])
    func exactlyOneMovieRowWhenNoRatingIsReleased(separator: CollectionExportCSVSeparator) async throws {
        let inventory = try await Fixture.inventory(
            selected: Club.a, members: Club.members, backlog: CollectionExportHistory.backlog
        )
        let time = try Fixture.time()
        let variants: [(CollectionExportRatings, CollectionExportBacklogDecision, Int, Int)] = [
            (.all, .include, 20, 2), (.all, .exclude, 19, 3), (.none, .undecided, 0, 12), (.mine, .include, 9, 4)
        ]
        for (scope, decision, ratingCount, movieCount) in variants {
            let options = CollectionExportOptions(
                ratings: scope, backlogDecision: decision, reviewerNames: true, comments: true
            )
            let result = try await CollectionExportProjector.project(inventory, options: options, time: time)
            let (rows, decoded) = try await readBoth(result.document, separator: separator)
            let movies = rows.filter { $0[9] == "movie" }
            let ratings = rows.filter { $0[9] == "rating" }
            let emptyKeys = Set(movies.map { $0[10] })
            let ratedKeys = Set(ratings.map { $0[10] })
            #expect(rows.count == ratingCount + movieCount)
            #expect(movies.count == movieCount)
            #expect(ratings.count == ratingCount)
            #expect(emptyKeys.count == movieCount)
            #expect(emptyKeys.isDisjoint(with: ratedKeys))
            #expect(emptyKeys.union(ratedKeys).count == 12)
            #expect(decoded.films.count == 12)
            #expect(movies.allSatisfy { $0.dropFirst(22).allSatisfy { $0.isEmpty } })
            let backlog = rows.filter { $0[11] == "backlog" }
            #expect(backlog.map { $0[12] } == ["Matinee", "Nachspiel"])
            if scope == .all && decision == .include {
                let last = try #require(backlog.last)
                #expect(last[9] == "rating")
                #expect(last[22] == "R000020")
                #expect(last[23].isEmpty)
                #expect(last[24] == "Ehemalig")
                #expect(last[26] == "7")
                #expect(last[34] == "Früher gesehen")
            } else {
                #expect(backlog.allSatisfy { $0[9] == "movie" })
            }
            if scope == .mine {
                #expect(ratings.allSatisfy { $0[23] == "P000001" && $0[24] == "A" })
                #expect(ratings.map { $0[26] } == ["8", "6", "9", "9", "", "6", "7", "8", "5"])
            }
        }
    }

    @Test(arguments: [CollectionExportCSVSeparator.comma, .semicolon])
    func twoIdenticalEmptyRatingsRemainDifferentFromAnEmptyFilm(separator: CollectionExportCSVSeparator) async throws {
        let row = Club.row(95, nil, nil)
        let first = Movie(id: Club.id(96), title: "Alt", year: "1980", ratings: [row, row])
        let second = Movie(id: Club.id(97), title: "Alt", year: "1980")
        let options = CollectionExportOptions(movies: .watched, ratings: .all)
        let document = try await CollectionExportFieldFixture.document(watched: [first, second], options: options)
        let (rows, decoded) = try await readBoth(document, separator: separator)
        #expect(decoded.films.map { $0.ratings.count } == [2, 0])
        #expect(rows.map { $0[9] } == ["rating", "rating", "movie"])
        #expect(rows.map { $0[10] } == ["F000001", "F000001", "F000002"])
        #expect(rows.map { $0[22] } == ["R000001", "R000002", ""])
        #expect(rows.allSatisfy { $0.dropFirst(23).allSatisfy { $0.isEmpty } })
    }
}
#endif
