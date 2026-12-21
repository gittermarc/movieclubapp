#if targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

/// Authorize one real CSV. The interruption must revoke it even if the stores
/// already look identical when the pending read finally asks for the bytes.
@MainActor
struct CollectionExportRevocation {
    let stores: CollectionExportTestStores
    let opening: CollectionExportOpening
    let token: UUID

    static var sensitive: CollectionExportOptions {
        CollectionExportOptions(
            movies: .both, ratings: .all, backlogDecision: .include,
            reviewerNames: true, comments: true, locations: true
        )
    }

    static func check(_ interrupt: @MainActor (Self) async throws -> Void) async throws {
        let stores = try CollectionExportTestStores()
        defer { try? stores.resources.dispose() }
        await stores.groups.refresh()
        stores.publish(watched: YearInReviewHistory.watched, backlog: CollectionExportHistory.backlog)
        stores.users.selectedUser = YearInReviewHistory.a
        let opening = stores.openExport()
        defer { opening.close() }
        opening.configure(options: sensitive, format: .csv(.semicolon), generation: opening.generation)
        opening.prepare(generation: opening.generation)
        await opening.task?.value
        let token = opening.generation
        try #require(opening.preview?.ratingCount == 20)
        let confirmed = opening.confirm(generation: token)
        try #require(confirmed)
        try #require(opening.file(generation: token) != nil)
        let fixture = Self(stores: stores, opening: opening, token: token)
        try await interrupt(fixture)
        fixture.expectRevoked()
    }

    private func expectRevoked() {
        #expect(opening.file(generation: token) == nil)
        #expect(opening.generation != token)
        #expect(opening.preview == nil)
        #expect(opening.state == .unavailable)
        let lateConfirmation = opening.confirm(generation: token)
        #expect(!lateConfirmation)
        opening.configure(options: Self.sensitive, format: .csv(.comma), generation: token)
        opening.prepare(generation: token)
        #expect(opening.task == nil)
        #expect(opening.options == CollectionExportOptions())
        #expect(opening.format == .json)
        #expect(opening.file(generation: opening.generation) == nil)
        #expect(opening.state == .unavailable)
    }
}
#endif
