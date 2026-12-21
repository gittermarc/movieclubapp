#if DEBUG && targetEnvironment(simulator)
import Combine
import Foundation

/// One fixed clock and one optional cancellation checkpoint per isolated shell.
@MainActor
final class AppShellUITestExport: ObservableObject, RatingSyncTiming {
    let now = AppShellUITestExportData.now
    let calendar: Calendar
    let receiver = AppShellUITestExportReceiver.makeIfRequested()
    @Published private(set) var isHolding = false
    @Published private(set) var preparationFailed = false
    private var holdNextWrite = AppShellUITestConfiguration.holdsExport

    init() {
        var fixed = Calendar(identifier: .gregorian)
        fixed.locale = Locale(identifier: "de_DE")
        fixed.timeZone = .gmt
        calendar = fixed
    }

    func sleep(for seconds: TimeInterval) async throws { throw CancellationError() }

    func makeClubModel() -> ClubHomeModel {
        let instant = now
        let local = calendar
        return ClubHomeModel(now: { instant }, calendar: { local }, timeZone: { local.timeZone },
                             sleep: { _ in throw CancellationError() })
    }

    private(set) lazy var dependencies = makeDependencies()

    private func makeDependencies() -> CollectionExportDependencies {
        let time = CollectionExportTime(exportedAt: now, calendar: calendar,
                                        timeZone: calendar.timeZone, locale: Locale(identifier: "de_DE"))
        guard holdNextWrite else {
            return CollectionExportDependencies(time: { time }, writer: .standard)
        }
        let writer = CollectionExportWriter { [weak self] document, format, limit in
            guard let self else { throw CancellationError() }
            try await self.waitForCancellationIfRequested()
            return try await CollectionExportWriter.standard.encode(document, format, limit)
        }
        return CollectionExportDependencies(time: { time }, writer: writer)
    }

    private func waitForCancellationIfRequested() async throws {
        try Task.checkCancellation()
        guard holdNextWrite else { return }
        holdNextWrite = false
        let gate = AsyncStream<Void>.makeStream()
        isHolding = true
        defer {
            gate.continuation.finish()
            isHolding = false
        }
        // The stream has no producer. Only cancellation of the real job ends the wait.
        for await _ in gate.stream { }
        throw CancellationError()
    }

    /// Resolve the existing synthetic reader once at fixture startup. Opening Settings
    /// or the export must not perform discovery to make a named group eligible.
    func prepare(_ fixture: AppShellUITestFixture) async {
        guard !fixture.clubDataReady, fixture.preparationError == nil,
              fixture.discoveryReader.scenario == "shell-default" else { return }
        let movies = fixture.movieStore
        let users = fixture.userStore
        let context = movies.ratingWriteContext
        let group = AppShellUITestFixture.groupA
        let selected = AppShellUITestConfiguration.exportWithoutProfile ? nil : AppShellUITestExportData.a
        users.selectedUser = selected
        await fixture.groupStore.refresh()
        guard !Task.isCancelled else { return }
        guard context.groupId == group, users.users == AppShellUITestExportData.members,
              users.selectedUser == selected,
              let route = GroupContextStore.context(forGroupId: group, defaults: fixture.continuationResources.defaults),
              case .success = CollectionExportValidity.read(movies: movies, users: users,
                  groups: fixture.groupStore, expected: context, memberActivationID: users.groupActivationID)
        else {
            preparationFailed = true
            return
        }
        movies.currentGroupName = route.name
        fixture.clubDataReady = true
        fixture.isReady = true
    }
}
#endif
