#if targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

extension CollectionExportCSVParityTests {
    @Test(arguments: [CollectionExportCSVSeparator.comma, .semicolon])
    func allResolvedScopesAndEightGrantsMatchTheFieldReference(separator: CollectionExportCSVSeparator) async throws {
        typealias Source = CollectionExportFieldFixture
        let rig = try CollectionExportTestStores(groupID: Source.group)
        defer { try? rig.resources.dispose() }
        await rig.groups.refresh()
        var backlog = Source.backlog
        backlog.ratings = [
            Club.row(95, Source.member, 4, name: "Früher", comment: "Eigen"),
            Club.row(96, Club.b, nil, name: "Gast", comment: "Fremd")
        ]
        let members = [Source.member, Club.b]
        rig.publish(watched: [Source.watched], backlog: [backlog], members: members)
        rig.users.selectedUser = Source.member
        let source = try rig.capture().get()
        let inventory = try await source.validated()
        let zone = try #require(TimeZone(identifier: "Europe/Berlin"))
        let time = CollectionExportTime(
            exportedAt: Club.now, calendar: Calendar(identifier: .gregorian),
            timeZone: zone, locale: Locale(identifier: "de_DE")
        )
        let cases: [(CollectionExportMovies, CollectionExportRatings, CollectionExportBacklogDecision)] = [
            (.watched, .none, .undecided), (.watched, .mine, .undecided), (.watched, .all, .undecided),
            (.backlog, .none, .undecided), (.backlog, .mine, .include), (.backlog, .mine, .exclude),
            (.backlog, .all, .include), (.backlog, .all, .exclude),
            (.both, .none, .undecided), (.both, .mine, .include), (.both, .mine, .exclude),
            (.both, .all, .include), (.both, .all, .exclude)
        ]
        for (movies, ratings, decision) in cases {
            for mask in 0..<8 {
                let expected = CollectionExportJSONFieldMatrix.expected(movies, ratings, decision, mask)
                let reference = try #require(expected)
                let options = CollectionExportOptions(
                    movies: movies, ratings: ratings, backlogDecision: decision,
                    reviewerNames: mask & 1 != 0, comments: mask & 2 != 0, locations: mask & 4 != 0
                )
                let result = try await CollectionExportProjector.project(inventory, options: options, time: time)
                let (rows, decoded) = try await readBoth(result.document, separator: separator)
                #expect(decoded == reference, "Lists \(movies), ratings \(ratings), decision \(decision), mask \(mask)")
                if let watched = rows.first(where: { $0[11] == "watched" && $0[9] == "rating" }) {
                    #expect(watched[27] == "0")
                    #expect(watched[31] == "-2")
                    #expect(watched[19] == #"["Thriller","Drama","Thriller"]"#)
                    #expect(watched[20] == #"["Yun","Ari"]"#)
                    #expect(watched[21] == #"["Zoe","Ana"]"#)
                }
            }
        }
        #expect(rig.current(source))
        #expect(rig.movies.movies == [Source.watched])
        #expect(rig.movies.backlogMovies == [backlog])
        #expect(rig.users.users == members)
        #expect(rig.users.selectedUser == Source.member)
        #expect(rig.movies.pendingRatingChangesCount == 0)
    }
}
#endif
