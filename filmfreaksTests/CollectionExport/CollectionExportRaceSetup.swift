#if targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct CollectionExportRaceSetup {
    let stores: CollectionExportTestStores
    let gate = CollectionExportPausedWriter()
    let sensitive = CollectionExportOptions(
        movies: .watched, ratings: .all, reviewerNames: true, comments: true, locations: true
    )

    init() async throws {
        let stores = try CollectionExportTestStores()
        await stores.groups.refresh()
        stores.publish(watched: CollectionExportHistory.watched, backlog: CollectionExportHistory.backlog)
        self.stores = stores
    }

    func open() -> CollectionExportOpening {
        stores.openExport(writer: gate.writer)
    }

    func startAndHold(_ opening: CollectionExportOpening) async throws -> Task<Void, Never> {
        opening.prepare(generation: opening.generation)
        let task = try #require(opening.task)
        let held = await gate.waitUntilHeld(or: task)
        try #require(held)
        return task
    }

    func expectCalls(_ expected: [CollectionExportFormat], peak: Int, cancelledFirst: Bool) async {
        let calls = await gate.formats
        let concurrent = await gate.peak
        let cancelled = await gate.cancelledFirst
        #expect(calls == expected)
        #expect(concurrent == peak)
        #expect(cancelled == cancelledFirst)
    }
}
#endif
