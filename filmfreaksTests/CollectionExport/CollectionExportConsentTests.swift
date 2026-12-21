#if targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct CollectionExportConsentTests {
    @Test func aDecisionAndAnIdentifiableProfilePrecedePersonalWriting() async throws {
        let stores = try CollectionExportTestStores()
        defer { try? stores.resources.dispose() }
        await stores.groups.refresh()
        stores.publish(watched: YearInReviewHistory.watched, backlog: CollectionExportHistory.backlog)
        stores.users.selectedUser = nil
        let writes = TestEventCounter()
        let writer = CollectionExportWriter { document, format, limit in
            writes.increment()
            return try await CollectionExportWriter.standard.encode(document, format, limit)
        }
        let opening = stores.openExport(writer: writer)
        defer { opening.close() }
        var options = CollectionExportOptions(ratings: .mine, comments: true)
        opening.configure(options: options, format: .json, generation: opening.generation)
        opening.prepare(generation: opening.generation)
        #expect(opening.state == .failed(.backlogDecisionRequired))
        #expect(opening.task == nil)
        #expect(opening.preview == nil)
        options.decideBacklog(.include)
        opening.configure(options: options, format: .json, generation: opening.generation)
        opening.prepare(generation: opening.generation)
        await opening.task?.value
        #expect(opening.state == .failed(.profileRequired))
        #expect(opening.options == options)
        #expect(writes.value == 0)
        let full = try await opening.checkedExport(options: CollectionExportRevocation.sensitive, format: .json)
        #expect(full.preview.ratingCount == 20)
        #expect(writes.value == 1)
    }

    @Test func aRecoveredCacheAllowsOnlyAnExplicitResetAndNewRequest() async throws {
        let stores = try CollectionExportTestStores()
        defer { try? stores.resources.dispose() }
        await stores.groups.refresh()
        stores.publish(watched: YearInReviewHistory.watched)
        let movies = stores.movies
        let key = movies.groupKey(movies.currentGroupId)
        movies.cacheLoadErrors[key] = "Unlesbar"
        let opening = stores.openExport()
        defer { opening.close() }
        let before = opening.generation
        movies.cacheLoadErrors.removeValue(forKey: key)
        opening.prepare(generation: before)
        #expect(opening.state == .unavailable)
        #expect(opening.task == nil)
        opening.reset(generation: before)
        #expect(opening.state == .initial)
        #expect(opening.options == CollectionExportOptions())
        #expect(opening.generation != before)
        opening.prepare(generation: before)
        #expect(opening.task == nil)
        opening.prepare(generation: opening.generation)
        await opening.task?.value
        #expect(opening.preview?.filmCount == 10)
        #expect(!opening.isConfirmed)
    }

    @Test func anUnselectedForeignListRejectsTheEntireRequestAndClearsConsent() async throws {
        let stores = try CollectionExportTestStores()
        defer { try? stores.resources.dispose() }
        await stores.groups.refresh()
        stores.publish(watched: YearInReviewHistory.watched, backlog: [CollectionExportHistory.foreign])
        let opening = stores.openExport()
        defer { opening.close() }
        let choice = CollectionExportOptions(movies: .watched, ratings: .all, comments: true)
        opening.configure(options: choice, format: .csv(.comma), generation: opening.generation)
        opening.prepare(generation: opening.generation)
        await opening.task?.value
        #expect(opening.state == .unavailable)
        #expect(opening.options == CollectionExportOptions())
        #expect(opening.format == .json)
        #expect(opening.preview == nil)
        #expect(!opening.isConfirmed)
    }

    @Test func groupLabelsStayLocalAndAFreshFieldChoiceVoidsPreviouslyConfirmedBytes() async throws {
        let stores = try CollectionExportTestStores()
        defer { try? stores.resources.dispose() }
        await stores.groups.refresh()
        stores.publish(watched: YearInReviewHistory.watched)
        stores.movies.currentGroupName = YearInReviewHistory.group
        let opening = stores.openExport()
        defer { opening.close() }
        #expect(opening.localGroupName == "Aktuelle Gruppe")
        let full = CollectionExportRevocation.sensitive
        let checked = try await opening.checkedExport(options: full, format: .json)
        let token = opening.generation
        stores.movies.currentGroupName = "Meine private Runde"
        #expect(opening.localGroupName == "Meine private Runde")
        #expect(opening.isConfirmed)
        #expect(opening.file(generation: token) == checked.file)
        #expect(checked.file.data.range(of: Data(YearInReviewHistory.group.utf8)) == nil)
        #expect(checked.file.data.range(of: Data("Meine private Runde".utf8)) == nil)
        var reduced = full
        reduced.setReviewerNames(false)
        opening.configure(options: reduced, format: .json, generation: token)
        #expect(opening.preview == nil)
        #expect(!opening.isConfirmed)
        #expect(opening.file(generation: token) == nil)
        opening.configure(options: full, format: .json, generation: opening.generation)
        #expect(!opening.confirm(generation: token))
        #expect(opening.state == .initial)
        #expect(opening.task == nil)
    }
}
#endif
