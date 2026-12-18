import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieFeedbackLifecycleTests {
    let group = MovieTasteClubFixture.group

    func bind(_ rig: MovieFeedbackTestRig, reader: GroupDiscoveryTestReader? = nil,
              disk: MovieFeedbackDisk? = nil) async -> (CloudKitGroupStore, MovieFeedbackLifecycle) {
        let groups = CloudKitGroupStore(reader: reader ?? GroupDiscoveryTestReader(),
            defaults: rig.resources.defaults, notificationCenter: NotificationCenter())
        let lifecycle = MovieFeedbackLifecycle(movies: rig.movies, users: rig.users, groups: groups,
                                               disk: disk ?? rig.disk)
        await lifecycle.recover()
        #expect(groups.movieFeedback === lifecycle)
        return (groups, lifecycle)
    }

    func seed(_ rig: MovieFeedbackTestRig, _ store: MovieFeedbackStore,
              movieID: Int = 801) async throws -> MovieFeedbackContext {
        let context = try await rig.loadedContext(store)
        let entry = await store.hide(movieID: movieID, context: context)
        try #require(entry?.movieID == movieID)
        return context
    }

    /// A valid lease from another owner cannot bypass the persisted group boundary.
    func expectBlocked(_ disk: MovieFeedbackDisk, scope: MovieFeedbackScope) async throws {
        let late = MovieFeedbackEntry(movieID: 805, changeID: MovieTasteClubFixture.id(71))
        for operation in [MovieFeedbackOperation.load, .hide(late)] {
            do {
                _ = try await disk.perform(operation, scope: scope, lease: MovieFeedbackLease())
                Issue.record("A closed group accepted feedback")
            } catch let error as MovieFeedbackError {
                #expect(error == .blocked)
            }
        }
    }

    @Test func bothReceiversRunBeforeHandoffAndOnlyTheNamedGroupIsRemoved() async throws {
        let rig = try MovieFeedbackTestRig(groupID: nil)
        defer { rig.dispose() }
        let (groups, lifecycle) = await bind(rig)
        let store = lifecycle.store
        let local = try await seed(rig, store)
        rig.activate(group)
        let other = try await seed(rig, store, movieID: 802)
        rig.activate("default")
        let first = try await seed(rig, store, movieID: 803)
        rig.users.selectedUser = MovieTasteClubFixture.generous
        let second = try await seed(rig, store, movieID: 804)
        let archive = MovieFeedbackArchive(root: rig.resources.rootURL)
        let localBytes = try Data(contentsOf: archive.url(for: local.scope))
        let otherBytes = try Data(contentsOf: archive.url(for: other.scope))
        let firstFile = archive.url(for: first.scope)
        let secondFile = archive.url(for: second.scope)
        let files = FileManager.default
        let premature = await lifecycle.authorizeCleanup(groupID: group)
        #expect(!premature)

        var signals: [String] = []
        groups.launchSelectionAccessDidEnd = { signals.append("selection:" + $0) }
        groups.reminderAccessDidEnd = { signals.append("reminders:" + $0) }
        try await groups.performGroupRemoval(groupID: "default", ticket: groups.discoveryTicket) {
            signals.append("confirmed")
        }
        #expect(signals == ["confirmed", "selection:default", "reminders:default"])
        #expect(lifecycle.pending["default"] == .ended)
        #expect(store.entries.isEmpty)
        let stale = await store.hide(movieID: 805, context: second)
        #expect(stale == nil)
        try await expectBlocked(rig.disk, scope: second.scope)
        #expect(files.fileExists(atPath: firstFile.path))
        #expect(files.fileExists(atPath: secondFile.path))

        // The historical directory for nil and "default" is the same. Removing
        // it must neither erase local feedback nor bypass pending authorization.
        rig.resources.persistence.deleteGroupData(groupId: "default")
        #expect(files.fileExists(atPath: firstFile.path))
        let removed = await lifecycle.authorizeCleanup(groupID: "default")
        #expect(removed)
        #expect(lifecycle.pending.isEmpty)
        #expect(!files.fileExists(atPath: firstFile.path))
        #expect(!files.fileExists(atPath: secondFile.path))
        try await expectBlocked(rig.disk, scope: first.scope)
        #expect(!files.fileExists(atPath: firstFile.path))
        let localAfter = try Data(contentsOf: archive.url(for: local.scope))
        let otherAfter = try Data(contentsOf: archive.url(for: other.scope))
        #expect(localAfter == localBytes)
        #expect(otherAfter == otherBytes)
    }

    @Test func offlineDiscoveryTemporaryMembershipLossAndFailedLeaveKeepFeedback() async throws {
        let rig = try MovieFeedbackTestRig()
        defer { rig.dispose() }
        let reader = GroupDiscoveryTestReader()
        let (groups, lifecycle) = await bind(rig, reader: reader)
        let store = lifecycle.store
        let original = try await seed(rig, store)
        let expected = store.entries
        var signals: [String] = []
        groups.launchSelectionAccessDidEnd = { signals.append($0) }
        groups.reminderAccessDidEnd = { signals.append($0) }
        do {
            try await groups.performGroupRemoval(groupID: group, ticket: groups.discoveryTicket) {
                throw GroupDiscoveryTestFixtures.denied
            }
            Issue.record("A rejected removal appeared successful")
        } catch let error as GroupDiscoveryFailure {
            #expect(error.kind == .permissionDenied)
        }
        reader.account = .temporarilyUnavailable
        let failed = await groups.refresh()
        #expect(failed.phase == .failed)
        rig.users.users = []
        #expect(store.context == nil)
        rig.activate("anderes-kino")
        rig.activate(group)
        let restored = try await rig.loadedContext(store)
        #expect(restored.scope == original.scope)
        #expect(restored != original)
        #expect(store.entries == expected)
        #expect(lifecycle.pending.isEmpty)
        #expect(signals.isEmpty)
    }
}
