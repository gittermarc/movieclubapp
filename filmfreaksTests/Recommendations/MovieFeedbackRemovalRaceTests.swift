import Foundation
import Testing
@testable import filmfreaks

extension MovieFeedbackLifecycleTests {
    @Test func lateConfirmationClosesOnlyTheOriginalGroupWithoutRoutingInANewSession() async throws {
        let rig = try MovieFeedbackTestRig()
        defer { rig.dispose() }
        let (groups, lifecycle) = await bind(rig)
        let store = lifecycle.store
        let original = try await seed(rig, store)
        let url = rig.disk.archive.url(for: original.scope)
        var signals: [String] = []
        groups.launchSelectionAccessDidEnd = { signals.append($0) }
        groups.reminderAccessDidEnd = { signals.append($0) }
        do {
            try await groups.performGroupRemoval(groupID: group, ticket: groups.discoveryTicket) {
                groups.invalidateDiscoverySession()
                rig.activate("studio-west")
            }
            Issue.record("A superseded action received routing permission")
        } catch let error as GroupDiscoveryFailure {
            #expect(error.kind == .superseded)
        }
        #expect(signals.isEmpty)
        #expect(lifecycle.pending[group] == .ended)
        #expect(FileManager.default.fileExists(atPath: url.path))
        try await expectBlocked(rig.disk, scope: original.scope)
        let next = try await seed(rig, store, movieID: 809)
        #expect(next.scope.groupID == "studio-west")
        #expect(store.entries.map(\.movieID) == [809])
    }

    @Test func unsuccessfulEndMarkerWriteRetainsReservationAndAllowsConfirmedRetry() async throws {
        let rig = try MovieFeedbackTestRig()
        defer { rig.dispose() }
        let (groups, lifecycle) = await bind(rig)
        let context = try await seed(rig, lifecycle.store)
        let url = rig.disk.archive.url(for: context.scope)
        try await groups.performGroupRemoval(groupID: group, ticket: groups.discoveryTicket) {
            // Reservation is already durable. Only the next write is denied.
            rig.files.arm(.failControlWrite)
        }
        #expect(lifecycle.hasFailure)
        #expect(lifecycle.pending[group] == .ended)
        let fresh = MovieFeedbackDisk(root: rig.resources.rootURL)
        let recovery = try await fresh.recoverRemovals()
        #expect(recovery.pending[group] == .prepared)
        #expect(FileManager.default.fileExists(atPath: url.path))
        try await expectBlocked(fresh, scope: context.scope)
        let finished = await lifecycle.authorizeCleanup(groupID: group)
        #expect(finished)
        #expect(!lifecycle.hasFailure)
        #expect(!FileManager.default.fileExists(atPath: url.path))
        try await expectBlocked(fresh, scope: context.scope)
    }

    @Test func reservationRetiresHeldWriterAndSecondWindowBeforeRemoval() async throws {
        let rig = try MovieFeedbackTestRig()
        defer { rig.dispose() }
        let (groups, lifecycle) = await bind(rig)
        let store = lifecycle.store
        let context = try await seed(rig, store)
        let oldDisk = MovieFeedbackDisk(root: rig.resources.rootURL)
        let gate = rig.files.gate
        let secondEntered = TestEventCounter()
        let confirmed = TestEventCounter()
        let writesBefore = rig.files.writes.value
        rig.files.arm(.holdRead)
        let first = Task { @MainActor in
            return await store.hide(movieID: 802, context: context)
        }
        let second = Task { @MainActor in
            try await gate.started.wait()
            secondEntered.increment()
            return await store.hide(movieID: 803, context: context)
        }
        let removal = Task { @MainActor in
            try await secondEntered.wait()
            try await groups.performGroupRemoval(groupID: group, ticket: groups.discoveryTicket) {
                confirmed.increment()
            }
        }
        do {
            let firstResult = try await gate.whileHeld(operation: first) {
                try await dataSafetyEventually("Reservation did not revoke the held writer") {
                    store.context != context
                }
                #expect(store.entries.isEmpty)
                #expect(confirmed.value == 0)
            }
            let secondResult = try await second.value
            try await removal.value
            #expect(firstResult == nil)
            #expect(secondResult == nil)
        } catch {
            second.cancel()
            removal.cancel()
            _ = try? await second.value
            _ = try? await removal.value
            throw error
        }
        #expect(confirmed.value == 1)
        #expect(rig.files.writes.value == writesBefore)
        #expect(lifecycle.pending[group] == .ended)
        let cleaned = await lifecycle.authorizeCleanup(groupID: group)
        #expect(cleaned)
        try await expectBlocked(oldDisk, scope: context.scope)
        #expect(!FileManager.default.fileExists(atPath: oldDisk.archive.groupDirectory(group).path))
    }
}
