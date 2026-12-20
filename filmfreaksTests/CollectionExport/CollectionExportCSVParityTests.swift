#if targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct CollectionExportCSVParityTests {
    typealias Club = YearInReviewHistory
    typealias Fixture = CollectionExportProjectionFixture

    /// Decode both files independently. The separator comes from the test contract.
    func readBoth(
        _ document: CollectionExportDocument, separator: CollectionExportCSVSeparator
    ) async throws -> (rows: [[String]], decoded: CollectionExportDocument) {
        let delimiter: UInt8 = separator == .comma ? 44 : 59
        let json = try await CollectionExportJSON.encode(document)
        let csv = try await CollectionExportCSV.encode(document, separator: separator)
        let fromJSON = try CollectionExportJSONReader.read(json.data)
        let fromCSV = try CollectionExportCSVReader.document(csv.data, delimiter: delimiter)
        let rows = try CollectionExportCSVReader.rows(csv.data, delimiter: delimiter)
        try #require(rows.allSatisfy { $0.count == 35 })
        #expect(fromCSV == fromJSON)
        #expect(fromCSV == document)
        return (rows, fromCSV)
    }

    @Test(arguments: [CollectionExportCSVSeparator.comma, .semicolon])
    func watchedMatchesAllNineteenHandwrittenPositions(separator: CollectionExportCSVSeparator) async throws {
        let inventory = try await Fixture.inventory(selected: nil, members: Club.members, backlog: [])
        let time = try Fixture.time()
        try #require(inventory.watched == Club.watched)
        try #require(time.exportedAt == Club.now)
        let options = CollectionExportOptions(
            movies: .watched, ratings: .all, reviewerNames: true, comments: true, locations: true
        )
        let result = try await CollectionExportProjector.project(inventory, options: options, time: time)
        let (rows, decoded) = try await readBoth(result.document, separator: separator)
        let utc = try #require(TimeZone(secondsFromGMT: 0))
        let reference = CollectionExportJSONHistoryReference.watched(zoneID: utc.identifier)
        #expect(decoded == reference)
        #expect(rows.count == 20)
        #expect(Set(rows.map { $0[10] }).count == 10)
        #expect(rows.filter { $0[9] == "movie" }.map { $0[12] } == ["Licht"])

        let ratings = rows.filter { $0[9] == "rating" }
        #expect(ratings.count == 19)
        #expect(Set(ratings.map { $0[10] }).count == 9)
        #expect(ratings.filter { $0[23] == "P000001" }.count == 9)
        #expect(ratings.filter { $0[23] == "P000002" }.count == 7)
        #expect(ratings.filter { $0[23] == "P000003" }.count == 3)
        #expect(ratings.filter { !$0[26].isEmpty }.count == 16)
        let noVerdict = ratings.filter { $0[26].isEmpty }
        #expect(noVerdict.filter { $0[34].isEmpty }.map { $0[22] } == ["R000002"])
        #expect(noVerdict.filter { !$0[34].isEmpty }.map { $0[34] } == ["Nur Text", "Noch einmal sehen"])
        let year = ratings.filter { $0[16].hasPrefix("2026-") }
        #expect(Set(year.map { $0[10] }).count == 4)
        #expect(year.count == 11)
        #expect(decoded.films.filter { $0.watchedDay?.hasPrefix("2026-") == true }.count == 5)
        let bridge = rows.filter { $0[12] == "Brücke" }
        try #require(bridge.count == 3)
        #expect(bridge[0][26] == "8")
        #expect(bridge[1][27] == "3")
        #expect(bridge[1][31] == "3")
        #expect(bridge[2][34] == "Nur Text")
        #expect(bridge.allSatisfy { $0[19] == #"["Thriller"]"# })
        let mist = rows.filter { $0[12] == "Nebel" }
        #expect(mist.map { $0[26] } == ["9", ""])
        #expect(mist.map { $0[34] } == ["", "Noch einmal sehen"])
        let undated = try #require(rows.first { $0[12] == "Ohne Datum" })
        #expect(undated[15].isEmpty && undated[16].isEmpty)
        #expect(undated[24] == "B" && undated[26] == "4")
        let ice = try #require(rows.first { $0[12] == "Eis" })
        #expect(ice[16] == "2025-12-31")
        #expect(ice[25] == "2026-01-02T12:00:00.000Z")
    }
}
#endif
