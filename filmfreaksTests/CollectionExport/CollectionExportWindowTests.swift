#if targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct CollectionExportWindowTests {
    private func begin(_ shell: AppShellState, _ stores: CollectionExportTestStores) throws -> CollectionExportOpening? {
        let moment = try CollectionExportProjectionFixture.time()
        return shell.collectionExport.begin(
            movies: stores.movies, users: stores.users, groups: stores.groups,
            expected: stores.movies.ratingWriteContext, time: { moment }
        )
    }

    private func start(_ shell: AppShellState, _ stores: CollectionExportTestStores) throws -> CollectionExportOpening {
        let value = try begin(shell, stores)
        return try #require(value)
    }

    enum Exit: Sendable { case tab, path, presentation, context }

    @Test(arguments: [Exit.tab, .path, .presentation, .context])
    func settingsExitAndImmediateReturnRetireOnlyTheOriginatingWindow(exit: Exit) async throws {
        let stores = try CollectionExportTestStores()
        defer { try? stores.resources.dispose() }
        await stores.groups.refresh()
        stores.publish(watched: YearInReviewHistory.watched)
        let left = AppShellState()
        let right = AppShellState()
        let context = stores.movies.ratingWriteContext
        for shell in [left, right] {
            shell.activate(context: context)
            let beforeSettings = try begin(shell, stores)
            #expect(beforeSettings == nil)
            shell.selectedTab = .settings
        }
        let first = try start(left, stores)
        let second = try start(right, stores)
        defer { right.collectionExport.end(id: second.id) }
        #expect(first.id != second.id)
        let duplicate = try begin(left, stores)
        #expect(duplicate == nil)
        #expect(left.settingsPath.isEmpty)
        #expect(left.presentation == nil)
        let options = CollectionExportRevocation.sensitive
        let original = try await first.checkedExport(options: options, format: .csv(.comma))
        let other = try await second.checkedExport(options: CollectionExportOptions(), format: .json)
        let token = first.generation
        left.activate(context: context)
        #expect(first.file(generation: token) == original.file)

        switch exit {
        case .tab:
            left.selectedTab = .movies
            left.selectedTab = .settings
        case .path:
            left.settingsPath = [.appearance]
            left.settingsPath = []
        case .presentation:
            left.presentation = .users
            left.presentation = nil
        case .context:
            left.activate(context: MovieRatingWriteContext(groupId: context.groupId, activationID: UUID()))
            let rejected = try begin(left, stores)
            #expect(rejected == nil)
            left.activate(context: context)
        }
        #expect(left.collectionExport.opening == nil)
        #expect(first.file(generation: token) == nil)
        #expect(first.options == CollectionExportOptions())
        #expect(first.state == .unavailable)
        #expect(second.file(generation: second.generation) == other.file)
        let fresh = try start(left, stores)
        defer { left.collectionExport.end(id: fresh.id) }
        left.collectionExport.end(id: first.id)
        #expect(left.collectionExport.opening === fresh)
        #expect(fresh.state == .initial)
        #expect(!fresh.isConfirmed)
        #expect(fresh.task == nil)
    }

    @Test func aRetainedCallbackCannotUseAnOpeningAfterItsShellIsGone() async throws {
        let stores = try CollectionExportTestStores()
        defer { try? stores.resources.dispose() }
        await stores.groups.refresh()
        stores.publish(watched: YearInReviewHistory.watched)
        weak var owner: AppShellState?
        let opening: CollectionExportOpening
        let token: UUID
        do {
            let shell = AppShellState()
            owner = shell
            shell.activate(context: stores.movies.ratingWriteContext)
            shell.selectedTab = .settings
            opening = try start(shell, stores)
            _ = try await opening.checkedExport(options: CollectionExportRevocation.sensitive, format: .json)
            token = opening.generation
            #expect(shell.collectionExport.opening === opening)
        }
        #expect(owner == nil)
        #expect(opening.file(generation: token) == nil)
        #expect(opening.state == .unavailable)
        #expect(opening.options == CollectionExportOptions())
        opening.reset(generation: opening.generation)
        #expect(opening.state == .unavailable)
    }
}
#endif
