import Foundation
import Testing
@testable import filmfreaks

extension MovieFeedbackLifecycleTests {
    @Test func reservationFailurePreventsSideEffectsAndKeepsExistingFile() async throws {
        let rig = try MovieFeedbackTestRig()
        defer { rig.dispose() }
        let (groups, lifecycle) = await bind(rig)
        let context = try await seed(rig, lifecycle.store)
        let url = rig.disk.archive.url(for: context.scope)
        let original = try Data(contentsOf: url)
        var calls: [String] = []
        groups.launchSelectionAccessDidEnd = { calls.append($0) }
        groups.reminderAccessDidEnd = { calls.append($0) }
        rig.files.arm(.failControlWrite)
        do {
            try await groups.performGroupRemoval(groupID: group, ticket: groups.discoveryTicket) {
                calls.append("delete")
            }
            Issue.record("Removal started without a durable reservation")
        } catch {
            #expect(error is MovieFeedbackError)
        }
        #expect(calls.isEmpty)
        let unchanged = try Data(contentsOf: url)
        #expect(unchanged == original)
        let newContext = try await rig.loadedContext(lifecycle.store)
        #expect(newContext.scope == context.scope)
        #expect(lifecycle.store.entries.map(\.movieID) == [801])
    }

    @Test func interruptedReservationWaitsForExplicitLocalDecision() async throws {
        let rig = try MovieFeedbackTestRig()
        defer { rig.dispose() }
        let context = try await seed(rig, rig.makeStore())
        let url = rig.disk.archive.url(for: context.scope)
        let original = try Data(contentsOf: url)
        try await rig.disk.reserve(group)

        let fresh = MovieFeedbackDisk(root: rig.resources.rootURL)
        let (groups, lifecycle) = await bind(rig, disk: fresh)
        #expect(lifecycle.pending[group] == .prepared)
        let implicit = await lifecycle.authorizeCleanup(groupID: group)
        #expect(!implicit)
        try await expectBlocked(fresh, scope: context.scope)
        let unchanged = try Data(contentsOf: url)
        #expect(unchanged == original)
        let explicit = await lifecycle.resolveInterruptedRemoval(groupID: group)
        #expect(explicit)
        #expect(groups.movieFeedback === lifecycle)
        #expect(lifecycle.pending.isEmpty)
        #expect(!FileManager.default.fileExists(atPath: url.path))
        try await expectBlocked(rig.disk, scope: context.scope)
    }

    @Test func interruptedReservationNeedsFreshAccessToReopenTheUnchangedProfile() async throws {
        let rig = try MovieFeedbackTestRig()
        defer { rig.dispose() }
        let context = try await seed(rig, rig.makeStore())
        let url = rig.disk.archive.url(for: context.scope)
        let original = try Data(contentsOf: url)
        try await rig.disk.reserve(group)
        let reader = GroupDiscoveryTestReader()
        let accessible = GroupDiscoveryTestFixtures.context(id: group)
        reader.add(accessible)
        let (groups, lifecycle) = await bind(rig, reader: reader)
        _ = await groups.refresh()
        try #require(groups.canUseCloudActions(for: accessible))

        reader.account = .temporarilyUnavailable
        let offline = await lifecycle.verifyReservation(groupID: group)
        #expect(!offline)
        #expect(lifecycle.pending[group] == .prepared)
        try await expectBlocked(rig.disk, scope: context.scope)
        reader.account = .available
        let before = reader.requestedRoots.count
        let verified = await lifecycle.verifyReservation(groupID: group)
        #expect(verified)
        #expect(groups.movieFeedback === lifecycle)
        #expect(reader.requestedRoots.count > before)
        let restored = try await rig.loadedContext(lifecycle.store)
        #expect(restored.scope == context.scope)
        #expect(lifecycle.store.entries.map(\.movieID) == [801])
        let unchanged = try Data(contentsOf: url)
        #expect(unchanged == original)
    }
}
