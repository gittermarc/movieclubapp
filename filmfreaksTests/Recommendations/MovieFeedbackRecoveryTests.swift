import Foundation
import Testing
@testable import filmfreaks

extension MovieFeedbackLifecycleTests {
    @Test func cancelledHandoffSurvivesRelaunchWithoutPermissionToRemoveFiles() async throws {
        let rig = try MovieFeedbackTestRig()
        defer { rig.dispose() }
        let scope = MovieFeedbackScope(groupID: group, memberID: MovieTasteClubFixture.strict.id)
        let original: Data
        let url = rig.disk.archive.url(for: scope)
        do {
            let (groups, lifecycle) = await bind(rig)
            _ = try await seed(rig, lifecycle.store)
            original = try Data(contentsOf: url)
            let ended = TestEventCounter()
            let handoff = TestEventCounter()
            let action = Task { @MainActor in
                try await groups.performGroupRemoval(groupID: group, ticket: groups.discoveryTicket) {}
                ended.increment()
                try await handoff.wait()
                return await lifecycle.authorizeCleanup(groupID: group)
            }
            do {
                try await ended.wait()
            } catch {
                action.cancel()
                _ = try? await action.value
                throw error
            }
            action.cancel()
            do {
                _ = try await action.value
                Issue.record("The cancelled handoff authorized local deletion")
            } catch is CancellationError {}
        }

        let fresh = MovieFeedbackDisk(root: rig.resources.rootURL)
        let (_, relaunched) = await bind(rig, disk: fresh)
        #expect(relaunched.pending[group] == .ended)
        let unchanged = try Data(contentsOf: url)
        #expect(unchanged == original)
        try await expectBlocked(fresh, scope: scope)
        try await dataSafetyEventually("Blocked activation disclosed feedback") {
            relaunched.store.state.error == .blocked
        }
        #expect(relaunched.store.state.snapshot == nil)
        let finished = await relaunched.authorizeCleanup(groupID: group)
        #expect(finished)
        #expect(!FileManager.default.fileExists(atPath: url.path))
        try await expectBlocked(rig.disk, scope: scope)
        #expect(!FileManager.default.fileExists(atPath: url.path))
    }

    @Test func failedRemovalIsVisibleAndOnlyAuthorizedWorkResumesOnLaunch() async throws {
        let rig = try MovieFeedbackTestRig()
        defer { rig.dispose() }
        let (groups, lifecycle) = await bind(rig)
        let context = try await seed(rig, lifecycle.store)
        let url = rig.disk.archive.url(for: context.scope)
        try await groups.performGroupRemoval(groupID: group, ticket: groups.discoveryTicket) {}
        rig.files.arm(.failRemoval)
        let finished = await lifecycle.authorizeCleanup(groupID: group)
        #expect(!finished)
        #expect(lifecycle.hasFailure)
        #expect(lifecycle.pending[group] == .cleaning)
        #expect(FileManager.default.fileExists(atPath: url.path))
        try await expectBlocked(rig.disk, scope: context.scope)

        let fresh = MovieFeedbackDisk(root: rig.resources.rootURL)
        let (_, relaunched) = await bind(rig, disk: fresh)
        #expect(relaunched.pending.isEmpty)
        #expect(!relaunched.hasFailure)
        #expect(!FileManager.default.fileExists(atPath: url.path))
        try await expectBlocked(rig.disk, scope: context.scope)
        try await expectBlocked(fresh, scope: context.scope)
        #expect(!FileManager.default.fileExists(atPath: url.path))
    }

    @Test func failedAuthorizationWriteCannotDeleteDataAndCanBeRetried() async throws {
        let rig = try MovieFeedbackTestRig()
        defer { rig.dispose() }
        let (groups, lifecycle) = await bind(rig)
        let context = try await seed(rig, lifecycle.store)
        let url = rig.disk.archive.url(for: context.scope)
        let original = try Data(contentsOf: url)
        try await groups.performGroupRemoval(groupID: group, ticket: groups.discoveryTicket) {}
        rig.files.arm(.failControlWrite)
        let first = await lifecycle.authorizeCleanup(groupID: group)
        #expect(!first)
        #expect(lifecycle.hasFailure)
        let afterFailure = try Data(contentsOf: url)
        #expect(afterFailure == original)
        await lifecycle.recover()
        #expect(lifecycle.pending[group] == .ended)
        let afterRecovery = try Data(contentsOf: url)
        #expect(afterRecovery == original)
        let second = await lifecycle.authorizeCleanup(groupID: group)
        #expect(second)
        #expect(!FileManager.default.fileExists(atPath: url.path))
    }
}
