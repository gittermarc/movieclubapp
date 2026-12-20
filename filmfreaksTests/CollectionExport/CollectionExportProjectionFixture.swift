#if targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

@MainActor
enum CollectionExportProjectionFixture {
    static func time() throws -> CollectionExportTime {
        let zone = try #require(TimeZone(secondsFromGMT: 0))
        return CollectionExportTime(
            exportedAt: YearInReviewHistory.now, calendar: Calendar(identifier: .gregorian),
            timeZone: zone, locale: Locale(identifier: "de_DE")
        )
    }

    static func inventory(
        selected: User? = YearInReviewHistory.a, members: [User] = YearInReviewHistory.members,
        backlog: [Movie] = CollectionExportHistory.backlog
    ) async throws -> CollectionExportInventory {
        let rig = try CollectionExportTestStores()
        defer { try? rig.resources.dispose() }
        await rig.groups.refresh()
        rig.publish(watched: YearInReviewHistory.watched, backlog: backlog, members: members)
        rig.users.selectedUser = selected
        let source = try rig.capture().get()
        let inventory = try await source.validated()
        try #require(rig.current(source))
        return inventory
    }

    static func failure(
        _ inventory: CollectionExportInventory, options: CollectionExportOptions
    ) async throws -> CollectionExportProjectionError? {
        let snapshot = try time()
        do {
            _ = try await CollectionExportProjector.project(inventory, options: options, time: snapshot)
            return nil
        } catch let error as CollectionExportProjectionError {
            return error
        }
    }
}
#endif
