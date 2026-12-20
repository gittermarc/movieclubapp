#if targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct CollectionExportJSONHistoryTests {
    private typealias Club = YearInReviewHistory
    private typealias Fixture = CollectionExportProjectionFixture

    @Test func watchedJSONMatchesEveryFieldOfAllNineteenPublishedRows() async throws {
        let inventory = try await Fixture.inventory(selected: nil, members: Club.members, backlog: [])
        let time = try Fixture.time()
        try #require(inventory.watched == Club.watched)
        try #require(time.exportedAt == Club.now)
        let options = CollectionExportOptions(
            movies: .watched, ratings: .all, reviewerNames: true, comments: true, locations: true
        )
        let projection = try await CollectionExportProjector.project(inventory, options: options, time: time)
        let first = try await CollectionExportJSON.encode(projection.document)
        let second = try await CollectionExportJSON.encode(projection.document)
        #expect(first.data == second.data)
        let decoded = try CollectionExportJSONReader.read(first.data)
        let utc = try #require(TimeZone(secondsFromGMT: 0))
        let expected = CollectionExportJSONHistoryReference.watched(zoneID: utc.identifier)
        #expect(decoded == expected)

        let films = decoded.films
        let rows = films.flatMap(\.ratings)
        #expect(films.count == 10)
        #expect(films.filter { !$0.ratings.isEmpty }.count == 9)
        #expect(rows.count == 19)
        #expect(rows.filter { $0.reviewerName == "A" }.count == 9)
        #expect(rows.filter { $0.reviewerName == "B" }.count == 7)
        #expect(rows.filter { $0.reviewerName == "C" }.count == 3)
        #expect(rows.compactMap(\.fazitScore).count == 16)
        let unscored = rows.filter { $0.fazitScore == nil }
        #expect(unscored.filter { $0.comment == nil }.map(\.ratingKey) == ["R000002"])
        #expect(unscored.compactMap(\.comment) == ["Nur Text", "Noch einmal sehen"])
        let dated = films.filter { $0.watchedDay?.hasPrefix("2026-") == true }
        #expect(dated.count == 5)
        #expect(dated.flatMap(\.ratings).count == 11)
    }

    @Test func backlogConsentAndPersonalScopeControlTheDecodedRows() async throws {
        let inventory = try await Fixture.inventory(selected: Club.a, members: Club.members,
                                                     backlog: CollectionExportHistory.backlog)
        let time = try Fixture.time()
        let variants: [(CollectionExportRatings, CollectionExportBacklogDecision, Int)] = [
            (.all, .include, 20), (.all, .exclude, 19), (.none, .undecided, 0), (.mine, .include, 9)
        ]
        for (scope, decision, count) in variants {
            let options = CollectionExportOptions(
                ratings: scope, backlogDecision: decision, reviewerNames: true, comments: true
            )
            let projection = try await CollectionExportProjector.project(inventory, options: options, time: time)
            let file = try await CollectionExportJSON.encode(projection.document)
            let decoded = try CollectionExportJSONReader.read(file.data)
            let films = decoded.films
            let rows = films.flatMap(\.ratings)
            #expect(decoded.selection.movies == .both)
            #expect(decoded.selection.ratings == scope)
            #expect(decoded.selection.backlogRatings == (decision == .include))
            #expect(decoded.selection.reviewerNames == (scope != .none))
            #expect(decoded.selection.comments == (scope != .none))
            #expect(!decoded.selection.locations)
            #expect(films.count == 12)
            #expect(rows.count == count)
            let backlog = films.filter { $0.list == .backlog }
            #expect(backlog.map(\.title) == ["Matinee", "Nachspiel"])
            #expect(backlog.map(\.filmKey) == ["F000011", "F000012"])
            #expect(backlog.first?.ratings.isEmpty == true)
            if scope == .all && decision == .include {
                let last = try #require(backlog.last?.ratings.first)
                #expect(last.ratingKey == "R000020")
                #expect(last.profileKey == nil)
                #expect(last.reviewerName == "Ehemalig")
                #expect(last.fazitScore == 7)
                #expect(last.comment == "Früher gesehen")
                #expect(last.updatedAt == "2024-12-01T12:00:00.000Z")
            } else {
                #expect(backlog.flatMap(\.ratings).isEmpty)
            }
            if scope == .mine {
                #expect(rows.allSatisfy { $0.reviewerName == "A" && $0.profileKey == "P000001" })
                #expect(rows.map(\.fazitScore) == [8, 6, 9, 9, nil, 6, 7, 8, 5])
                #expect(rows.compactMap(\.comment) == ["Noch einmal sehen"])
            }
        }
    }
}
#endif
