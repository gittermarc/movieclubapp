import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightCompletionGroupQueueTests {
    @Test func sameEventUUIDInTwoGroupsKeepsSeparateTokensRestoreAndACKs() async throws {
        let resources = DataSafetyResources(component: "completion-group-queue")
        defer { try? resources.dispose() }
        let journal = MovieNightCloudDirtyJournal(rootURL: resources.rootURL)
        let transport = CompletionBatchTransport()
        let probe = CompletionSyncProbe()
        var first = CompletionTestData.event()
        first.groupId = "A0B1C2D3-E4F5-4A6B-8C7D-1234567890AB"
        var second = first
        second.groupId = "default"
        first = try CompletionTestData.completed(first)
        second = try CompletionTestData.completed(second)
        let coordinator = probe.coordinator(transport: transport, journal: journal)
        #expect(coordinator.queueEventSave(first, groupId: first.groupId))
        #expect(coordinator.queueEventSave(second, groupId: second.groupId))
        let a = try #require(journal.entriesConfirmed(groupId: first.groupId).first)
        let b = try #require(journal.entriesConfirmed(groupId: second.groupId).first)
        #expect(a.token != b.token)
        let restoredProbe = CompletionSyncProbe()
        let restored = restoredProbe.coordinator(transport: transport, journal: journal)
        restored.restorePendingChangesFromJournal()
        #expect(restoredProbe.pending[first.groupId] == 1)
        #expect(restoredProbe.pending[second.groupId] == 1)
        await restored.flushNow()
        #expect(Set(restoredProbe.acknowledged.map(\.groupId)) == Set([first.groupId, second.groupId]))
        #expect(transport.records.count == 2)
        #expect(try journal.entriesConfirmed(groupId: first.groupId).isEmpty)
        #expect(try journal.entriesConfirmed(groupId: second.groupId).isEmpty)
        #expect(restoredProbe.failed.isEmpty)
    }
}
