#if targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct CollectionExportHistoryTests {
    private typealias Club = YearInReviewHistory
    private typealias History = CollectionExportHistory

    @Test func allPublishedPositionsSurviveWithoutAnAudienceOrYearFilter() async throws {
        let rig = try CollectionExportTestStores()
        defer { try? rig.resources.dispose() }
        await rig.groups.refresh()
        rig.publish(watched: Club.watched, members: Club.members)
        rig.users.selectedUser = Club.b
        let inventory = try await rig.capture().get().validated()
        let films = inventory.watched
        let rows = films.flatMap(\.ratings)
        #expect(films == Club.watched)
        #expect(inventory.backlog.isEmpty)
        #expect(inventory.members == Club.members)
        #expect(inventory.selectedUser == Club.b)
        #expect(films.count == 10)
        #expect(films.filter { !$0.ratings.isEmpty }.count == 9)
        #expect(rows.count == 19)
        #expect(rows.filter { $0.reviewerId == Club.a.id }.count == 9)
        #expect(rows.filter { $0.reviewerId == Club.b.id }.count == 7)
        #expect(rows.filter { $0.reviewerId == Club.c.id }.count == 3)
        #expect(rows.compactMap(\.fazitScore).count == 16)
        let withoutScore = rows.filter { $0.fazitScore == nil }
        let criteria = withoutScore.filter { !$0.scores.isEmpty && $0.comment == nil }
        let text = withoutScore.filter { $0.scores.isEmpty && $0.comment != nil }
        #expect(criteria.map(\.id) == [Club.id(52)])
        #expect(text.map(\.id) == [Club.id(53), Club.id(61)])

        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = Locale(identifier: "de_DE")
        calendar.timeZone = try #require(TimeZone(secondsFromGMT: 0))
        let year = calendar.component(.year, from: Club.now)
        let dated = films.filter { film in
            guard let date = film.watchedDate else { return false }
            return calendar.component(.year, from: date) == year
        }
        #expect(year == 2026)
        #expect(dated.count == 5)
        #expect(dated.flatMap(\.ratings).count == 11)
    }

    @Test func separateReviewsCriteriaAndHistoricalDatesRemainExact() async throws {
        let rig = try CollectionExportTestStores()
        defer { try? rig.resources.dispose() }
        await rig.groups.refresh()
        rig.publish(watched: Club.watched, members: Club.members)
        let inventory = try await rig.capture().get().validated()
        let films = Dictionary(uniqueKeysWithValues: inventory.watched.map { ($0.title, $0) })
        let bridge = try #require(films["Brücke"])
        #expect(bridge.ratings.map(\.reviewerId) == [Club.a.id, Club.b.id, Club.c.id])
        try #require(bridge.ratings.count == 3)
        #expect(bridge.ratings[0].fazitScore == 8)
        #expect(bridge.ratings[1].scores == [.action: 3, .music: 3])
        #expect(bridge.ratings[2].comment == "Nur Text")
        let fog = try #require(films["Nebel"])
        try #require(fog.ratings.count == 2)
        #expect(fog.ratings.map(\.reviewerId) == [Club.a.id, Club.a.id])
        #expect(fog.ratings[0].fazitScore == 9)
        #expect(fog.ratings[1].comment == "Noch einmal sehen")
        #expect(films["Licht"]?.ratings.isEmpty == true)
        let undated = try #require(films["Ohne Datum"])
        #expect(undated.watchedDate == nil)
        #expect(undated.ratings == [Club.row(62, Club.b, 4, updated: Club.now)])
        let ice = try #require(films["Eis"])
        #expect(ice.watchedDate == Club.instant("2025-12-31T12:00:00Z"))
        #expect(ice.ratings.first?.updatedAt == Club.instant("2026-01-02T12:00:00Z"))
    }

    @Test func backlogRetainsTheFormerMembersReviewAndTheEmptyFilm() async throws {
        let rig = try CollectionExportTestStores()
        defer { try? rig.resources.dispose() }
        await rig.groups.refresh()
        rig.publish(watched: History.watched, backlog: History.backlog)
        let inventory = try await rig.capture().get().validated()
        let films = inventory.watched + inventory.backlog
        #expect(films.count == 12)
        #expect(films.flatMap(\.ratings).count == 20)
        #expect(inventory.backlog.map(\.title) == ["Matinee", "Nachspiel"])
        #expect(inventory.backlog.map(\.year) == ["1998", "1998"])
        #expect(inventory.backlog.compactMap(\.watchedDate).isEmpty)
        #expect(inventory.backlog.first?.ratings.isEmpty == true)
        #expect(!inventory.members.contains(History.former))
        let after = try #require(inventory.backlog.last?.ratings.first)
        #expect(after.reviewerId == History.former.id)
        #expect(after.reviewerName == "Ehemalig")
        #expect(after.fazitScore == 7)
        #expect(after.comment == "Früher gesehen")
        #expect(after.updatedAt == Club.instant("2024-12-01T12:00:00Z"))
    }
}
#endif
