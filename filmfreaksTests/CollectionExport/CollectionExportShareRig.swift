#if DEBUG && targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

/// Real Settings route, local stores and PR05 writer. Only the external host is simulated.
@MainActor
final class CollectionExportShareRig {
    let stores: CollectionExportTestStores
    let shell: AppShellState
    let handoff = AppRatingHandoffCoordinator()
    let opening: CollectionExportOpening
    let writes: TestEventCounter
    private(set) var sheets: [CollectionExportShareSheet] = []
    private(set) var factories = 0
    var attach = true
    var visible = true
    var occupied = false
    var foreground = true
    var sourceID = UUID()
    var duringFactory: (@MainActor () -> Void)?

    init(_ stores: CollectionExportTestStores) throws {
        let shell = AppShellState()
        let context = stores.movies.ratingWriteContext
        shell.activate(context: context)
        shell.selectedTab = .settings
        shell.settingsPath = [.collectionExport]
        let window = shell.collectionExport
        let target = try #require(window.destinationID(for: context))
        let time = try CollectionExportProjectionFixture.time()
        let writes = TestEventCounter()
        let writer = CollectionExportWriter { document, format, limit in
            writes.increment()
            return try await CollectionExportWriter.standard.encode(document, format, limit)
        }
        let dependencies = CollectionExportDependencies(time: { time }, writer: writer)
        window.mount(target, movies: stores.movies, users: stores.users, groups: stores.groups,
                     dependencies: dependencies)
        self.stores = stores
        self.shell = shell
        self.writes = writes
        opening = try #require(window.opening)
    }

    static func check(
        format: CollectionExportFormat = .json,
        _ run: @MainActor (CollectionExportShareRig) async throws -> Void
    ) async throws {
        let stores = try CollectionExportTestStores()
        defer { try? stores.resources.dispose() }
        await stores.groups.refresh()
        stores.publish(watched: CollectionExportHistory.watched, backlog: CollectionExportHistory.backlog)
        stores.users.selectedUser = YearInReviewHistory.a
        let rig = try CollectionExportShareRig(stores)
        defer { rig.close() }
        try await rig.prepare(format)
        try await run(rig)
    }

    func close() {
        for sheet in sheets where sheet.isAttached { sheet.remove() }
        shell.collectionExport.end(id: opening.id)
    }

    func prepare(_ format: CollectionExportFormat) async throws {
        opening.configure(options: CollectionExportRevocation.sensitive,
                          format: format, generation: opening.generation)
        opening.prepare(generation: opening.generation)
        await opening.task?.value
        try #require(opening.preview?.ratingCount == 20)
        try #require(!opening.isConfirmed)
    }

    var route: CollectionExportShareRoute {
        CollectionExportShareRoute(navigation: shell, handoff: handoff)
    }

    func anchor() -> CollectionExportShareAnchor {
        let original = sourceID
        return CollectionExportShareAnchor(handoff: handoff, originID: opening.id) { [weak self] mounted in
            guard let self, self.sourceID == original, self.visible,
                  self.route.owns(self.opening, in: self.handoff) else { return false }
            return mounted || (self.foreground && !self.occupied)
        }
    }

    var presenter: CollectionExportSharePresenter {
        CollectionExportSharePresenter { [weak self] item, events, _ in
            guard let self else { return nil }
            self.factories += 1
            self.duringFactory?()
            return CollectionExportShareSheet(item, events, rig: self)
        }
    }

    func tap() {
        start(anchor: anchor())
    }

    func start(anchor: CollectionExportShareAnchor?, generation: UUID? = nil) {
        opening.share.start(opening: opening, generation: generation ?? opening.generation,
                            anchor: anchor, handoff: handoff, presenter: presenter)
    }

    func install(_ sheet: CollectionExportShareSheet) {
        sheets.append(sheet)
    }

    func mounted(_ index: Int = 0) async throws -> CollectionExportShareSheet {
        try await dataSafetyEventually("Der lokale Exportempfänger muss montiert werden.") {
            self.sheets.count > index
        }
        return try #require(sheets.dropFirst(index).first)
    }
}
#endif
