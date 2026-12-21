#if targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct CollectionExportReferenceTests {
    private typealias Club = YearInReviewHistory
    private typealias Matrix = CollectionExportMatrix
    private typealias People = CollectionExportReferencePeople

    @Test(arguments: [CollectionExportFormat.json, .csv(.semicolon), .csv(.comma)])
    func historyMatchesAllReleasedPositionsAndFields(format: CollectionExportFormat) async throws {
        let stores = try CollectionExportTestStores()
        defer { try? stores.resources.dispose() }
        await stores.groups.refresh()
        stores.publish(watched: Club.watched, backlog: CollectionExportHistory.backlog, members: Club.members)
        stores.users.selectedUser = Club.a
        let inventory = try await stores.capture().get().validated()
        let utc = try #require(TimeZone(secondsFromGMT: 0))
        let allowed = Matrix.selections.filter { Matrix.permits($0) }
        try #require(allowed.count == 61)
        for grant in allowed {
            let expected = CollectionExportReferenceHistory.document(grant, zoneID: utc.identifier)
            let preview = try await verify(stores, inventory, format, expected)
            #expect(!preview.hasAmbiguousOwnRatings)
            if grant.movies == .both {
                #expect(preview.filmCount == 12)
                let ratings: Int
                let rows: Int
                switch grant.ratings {
                case .all:
                    ratings = grant.backlogRatings ? 20 : 19
                    rows = 22
                case .mine:
                    ratings = 9
                    rows = 13
                case .none:
                    ratings = 0
                    rows = 12
                }
                #expect(preview.ratingCount == ratings)
                #expect(preview.csvDataRows == (format == .json ? nil : rows))
            }
        }

        // Separate observations on the same input. The year index never supplies expected export rows.
        let year = try Club.source().index(calendar: Club.calendar)
        let slice = try #require(year.years[2026])
        let combined = slice.byMember.values.reduce(0) { $0 + $1.count }
        #expect(slice.filmIDs.count == 5 && combined == 10)
        let start = Club.instant("2026-01-01T00:00:00Z")
        let end = Club.instant("2027-01-01T00:00:00Z")
        let dated = inventory.watched.filter { movie in
            guard let date = movie.watchedDate else { return false }
            return date >= start && date < end
        }
        #expect(dated.count == 5 && dated.flatMap(\.ratings).count == 11)
    }

    @Test(arguments: [CollectionExportFormat.json, .csv(.semicolon), .csv(.comma)])
    func namesakesAndSyntheticIDsNeverMergeRows(format: CollectionExportFormat) async throws {
        let stores = try CollectionExportTestStores()
        defer { try? stores.resources.dispose() }
        await stores.groups.refresh()
        let people = try People()
        let utc = try #require(TimeZone(secondsFromGMT: 0))
        stores.publish(watched: people.source, members: [people.first, people.second, people.migrated])
        let cases: [(People.Audience, User?, CollectionExportRatings)] = [
            (.club, nil, .all), (.firstJan, people.first, .mine), (.tessa, people.migrated, .mine)
        ]
        for (audience, profile, scope) in cases {
            stores.users.selectedUser = profile
            let inventory = try await stores.capture().get().validated()
            let grants = Matrix.selections.filter {
                $0.movies == .watched && $0.ratings == scope && !$0.backlogRatings
            }
            try #require(grants.count == 8)
            for grant in grants {
                let expected = People.document(audience, grant: grant, zoneID: utc.identifier)
                let preview = try await verify(stores, inventory, format, expected)
                #expect(preview.hasAmbiguousOwnRatings == (scope == .mine))
            }
        }
    }

    private func verify(
        _ stores: CollectionExportTestStores, _ inventory: CollectionExportInventory,
        _ format: CollectionExportFormat, _ expected: CollectionExportDocument
    ) async throws -> CollectionExportPreview {
        let options = Matrix.request(expected.selection)
        let time = try CollectionExportProjectionFixture.time()
        let frozen = try await CollectionExportProjector.project(inventory, options: options, time: time)
        let writer = CollectionExportWriter { document, output, limit in
            let matches = document == frozen.document && output == format
            #expect(matches, "writer input")
            return try await CollectionExportWriter.standard.encode(document, output, limit)
        }
        let opening = stores.openExport(writer: writer)
        defer { opening.close() }
        let (preview, file) = try await opening.checkedExport(options: options, format: format)
        try CollectionExportReferenceFile.check(file, format: format, frozen: frozen.document, expected: expected)
        #expect(preview.selection == expected.selection)
        #expect(preview.watchedCount == expected.films.filter { $0.list == .watched }.count)
        #expect(preview.backlogCount == expected.films.filter { $0.list == .backlog }.count)
        #expect(preview.filmsWithRatings == expected.films.filter { !$0.ratings.isEmpty }.count)
        #expect(preview.ratingCount == expected.films.flatMap(\.ratings).count)
        return preview
    }
}
#endif
