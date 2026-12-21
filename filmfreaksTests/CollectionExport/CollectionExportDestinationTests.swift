#if targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct CollectionExportDestinationTests {
    enum Exit: Sendable { case intent, tab, presentation, back }

    @Test(arguments: [Exit.intent, .tab, .presentation, .back])
    func evenAnImmediateReturnNeedsAFreshOpening(exit: Exit) async throws {
        let fixture = try await CollectionExportRaceSetup()
        let stores = fixture.stores
        defer { try? stores.resources.dispose() }
        let shell = AppShellState()
        let context = stores.movies.ratingWriteContext
        shell.activate(context: context)
        shell.selectedTab = .settings
        shell.settingsPath = [.collectionExport]
        let window = shell.collectionExport
        let now = try CollectionExportProjectionFixture.time()
        let clock = TestEventCounter()
        let dependencies = CollectionExportDependencies(time: {
            clock.increment()
            return now
        }, writer: .standard)
        @MainActor func mount(_ id: UUID) {
            window.mount(id, movies: stores.movies, users: stores.users, groups: stores.groups,
                         dependencies: dependencies)
        }

        let target = try #require(window.destinationID(for: context))
        mount(target)
        let first = try #require(window.opening)
        mount(target)
        #expect(window.opening === first && first.task == nil && clock.value == 0)
        first.choose(.full, generation: first.generation)
        first.choose(.backlog(.include), generation: first.generation)
        #expect(clock.value == 0)
        first.prepare(generation: first.generation)
        await first.task?.value
        try #require(first.preview?.ratingCount == 20)
        let token = first.generation
        let accepted = first.confirm(generation: token)
        try #require(accepted)

        switch exit {
        case .intent: shell.request(.settings)
        case .tab: shell.selectedTab = .movies
        case .presentation: shell.presentation = .users
        case .back: shell.settingsPath = []
        }
        #expect(window.opening == nil)
        #expect(window.destinationID(for: context) == nil)
        #expect(first.file(generation: token) == nil && first.preview == nil)
        mount(target)
        #expect(window.opening == nil)
        switch exit {
        case .intent:
            let command = try #require(shell.pendingIntent)
            shell.acknowledge(commandID: command.id)
        case .tab: shell.selectedTab = .settings
        case .presentation: shell.presentation = nil
        case .back: shell.settingsPath = [.collectionExport]
        }
        #expect(shell.settingsPath == [.collectionExport])
        let next = try #require(window.destinationID(for: context))
        #expect(next != target)
        mount(target)
        #expect(window.opening == nil)
        mount(next)
        let fresh = try #require(window.opening)
        defer { window.end(id: fresh.id) }
        window.end(id: first.id)
        first.choose(.full, generation: token)
        #expect(window.opening === fresh && fresh.id != first.id)
        #expect(fresh.state == .initial && fresh.options == CollectionExportOptions())
        #expect(fresh.format == .json && fresh.preview == nil && !fresh.isConfirmed)
        #expect(fresh.task == nil && clock.value == 1)
    }
}
#endif
