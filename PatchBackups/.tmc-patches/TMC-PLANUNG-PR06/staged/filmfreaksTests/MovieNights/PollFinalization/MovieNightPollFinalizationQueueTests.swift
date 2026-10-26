import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightPollFinalizationQueueTests {
    @Test func journalRestartKeepsSpecialTransportAndCommitsFinalPollBeforeRemovingToken() async throws {
        try await withPlanningFixture { f in
            let plan = try await FinalizationQueueTestSupport.seedAccepted(f)
            let transport = FinalizationQueueTestTransport()
            let first = FinalizationQueueTestSupport.queue(f, transport: transport)
            #expect(first.ensureFinalizationQueued(plan))
            #expect(first.ensureFinalizationQueued(plan))
            let queued = try f.nightJournal.entriesConfirmed(groupId: f.group)
            #expect(queued.count == 1 && queued.first?.finalizationPlan == plan)
            let queue = FinalizationQueueTestSupport.queue(f, transport: transport)
            queue.restorePendingChangesFromJournal()
            let key = MovieNightEventQueueKey(groupId: f.group, eventId: plan.resultEvent.id)
            #expect(queue.pendingEventSaves[key]?.finalizationPlan == plan)
            #expect(queue.pendingEventSaves[key]?.token == queued.first?.token)
            var checkedDurableBoundary = false
            queue.finalizationDidSync = { accepted, poll, authority in
                let rowsBeforeCommit = try f.nightJournal.entriesConfirmed(groupId: f.group)
                #expect(rowsBeforeCommit.first?.token == queued.first?.token)
                try await f.nights.acknowledgePollFinalization(accepted, poll: poll, authority: authority)
                let confirmed = try await f.local.loadConfirmed()
                #expect(confirmed.pollFinalizations.first?.phase == .resolved)
                #expect(confirmed.pollFinalizations.first?.cloudPending == false)
                let rowsAfterCommit = try f.nightJournal.entriesConfirmed(groupId: f.group)
                #expect(rowsAfterCommit.first?.token == queued.first?.token)
                checkedDurableBoundary = true
            }
            await queue.flushNow()
            let finalRows = try f.nightJournal.entriesConfirmed(groupId: f.group)
            #expect(checkedDurableBoundary)
            #expect(finalRows.isEmpty && queue.pendingEventSaves.isEmpty)
            #expect(transport.delivered == [plan])
            #expect(transport.ordinaryBatchCount == 0)
        }
    }

    @Test(arguments: [false, true])
    func failedFinalPollWriteOrReadBackRetainsTransportTokenUntilDurableAck(readBack: Bool) async throws {
        try await withPlanningFixture { f in
            let plan = try await FinalizationQueueTestSupport.seedAccepted(f)
            let transport = FinalizationQueueTestTransport()
            let queue = FinalizationQueueTestSupport.queue(f, transport: transport)
            #expect(queue.ensureFinalizationQueued(plan))
            let queued = try f.nightJournal.entriesConfirmed(groupId: f.group)
            f.files.failWrite("movieNights.json", readBack: readBack)
            await queue.flushNow()
            let retained = try f.nightJournal.entriesConfirmed(groupId: f.group)
            #expect(retained == queued)
            #expect(queue.pendingEventSaves.count == 1)
            #expect(transport.ordinaryBatchCount == 0)
            f.files.reset()
            await queue.flushNow()
            let removed = try f.nightJournal.entriesConfirmed(groupId: f.group)
            let confirmed = try await f.local.loadConfirmed()
            #expect(removed.isEmpty && queue.pendingEventSaves.isEmpty)
            #expect(confirmed.pollFinalizations.first?.phase == .resolved)
            #expect(confirmed.pollFinalizations.first?.cloudPending == false)
            #expect(transport.delivered == [plan, plan])
            #expect(transport.ordinaryBatchCount == 0)
        }
    }

    @Test func aNewerQueueTokenCannotBeRemovedByAnOlderDeliveryAck() async throws {
        try await withPlanningFixture { f in
            let plan = try await FinalizationQueueTestSupport.seedAccepted(f)
            let transport = FinalizationQueueTestTransport()
            let queue = FinalizationQueueTestSupport.queue(f, transport: transport)
            #expect(queue.ensureFinalizationQueued(plan))
            let before = try f.nightJournal.entriesConfirmed(groupId: f.group)
            let gate = SnapshotBuildTestGate()
            transport.deliveryGate = gate
            let flush = Task { await queue.flushNow() }
            try await dataSafetyEventually("Finalization delivery did not reach the controlled transport gate") { gate.isHolding }
            #expect(queue.queueEventSave(plan.resultEvent, groupId: f.group))
            let newer = try f.nightJournal.entriesConfirmed(groupId: f.group)
            #expect(newer.first?.token != before.first?.token)
            #expect(newer.first?.finalizationPlan == plan)
            gate.release()
            await flush.value
            let after = try f.nightJournal.entriesConfirmed(groupId: f.group)
            #expect(after == newer)
            let local = try await f.local.loadConfirmed()
            #expect(local.pollFinalizations.first?.phase == .eventCommitted)
            #expect(local.pollFinalizations.first?.cloudPending == true)
            #expect(transport.ordinaryBatchCount == 0)
        }
    }

    @Test func failedTransportTokenRemovalKeepsTargetProtectedAfterTheLocalFinalAck() async throws {
        try await withPlanningFixture { f in
            let plan = try await FinalizationQueueTestSupport.seedAccepted(f)
            let transport = FinalizationQueueTestTransport()
            let queue = FinalizationQueueTestSupport.queue(f, transport: transport)
            f.nights.cloudSyncCoordinator = queue
            #expect(queue.ensureFinalizationQueued(plan))
            f.files.failWrite(MovieNightCloudDirtyJournal.fileName)
            await queue.flushNow()
            let local = try await f.local.loadConfirmed()
            #expect(local.pollFinalizations.first?.phase == .resolved)
            #expect(local.pollFinalizations.first?.cloudPending == false)
            #expect(queue.pendingEventSaves.count == 1)
            #expect(f.nights.finalizationBlocksTarget(groupID: f.group, eventID: plan.resultEvent.id))
            f.files.reset()
            await queue.flushNow()
            let rows = try f.nightJournal.entriesConfirmed(groupId: f.group)
            #expect(rows.isEmpty && queue.pendingEventSaves.isEmpty)
            #expect(!f.nights.finalizationBlocksTarget(groupID: f.group, eventID: plan.resultEvent.id))
            #expect(transport.ordinaryBatchCount == 0)
        }
    }

    @Test func missingAdmissionAndProfileRoundTripCannotUseOrdinaryUpsertAsFallback() async throws {
        try await withPlanningFixture { f in
            let plan = try await FinalizationQueueTestSupport.seedAccepted(f)
            let transport = FinalizationQueueTestTransport()
            let queue = FinalizationQueueTestSupport.queue(f, transport: transport)
            #expect(queue.ensureFinalizationQueued(plan))
            let admission = queue.finalizationAdmission
            queue.finalizationAdmission = nil
            await queue.flushNow()
            #expect(transport.delivered.isEmpty && transport.ordinaryBatchCount == 0)
            queue.finalizationAdmission = admission
            queue.blockedFinalizations.removeAll()
            let gate = SnapshotBuildTestGate()
            transport.deliveryGate = gate
            let flush = Task { await queue.flushNow() }
            try await dataSafetyEventually("Delivery must retain its original profile authority") { gate.isHolding }
            f.users.selectedUser = f.namesake
            f.users.selectedUser = f.member
            gate.release()
            await flush.value
            let rows = try f.nightJournal.entriesConfirmed(groupId: f.group)
            #expect(rows.count == 1 && rows.first?.finalizationPlan == plan)
            #expect(transport.ordinaryBatchCount == 0)
            let local = try await f.local.loadConfirmed()
            #expect(local.pollFinalizations.first?.phase == .eventCommitted)
            #expect(local.pollFinalizations.first?.cloudPending == true)
        }
    }

    @Test func sourceRemovalAndReinsertionDuringDeliveryCannotReviveAnOldAck() async throws {
        try await withPlanningFixture { f in
            let plan = try await FinalizationQueueTestSupport.seedAccepted(f)
            let transport = FinalizationQueueTestTransport()
            let queue = FinalizationQueueTestSupport.queue(f, transport: transport)
            #expect(queue.ensureFinalizationQueued(plan))
            let originalPolls = f.nights.pollsByGroup[f.group]
            let gate = SnapshotBuildTestGate()
            transport.deliveryGate = gate
            let flush = Task { await queue.flushNow() }
            try await dataSafetyEventually("Original source lease must span the transport await") { gate.isHolding }
            f.nights.pollsByGroup[f.group] = []
            f.nights.pollsByGroup[f.group] = originalPolls
            gate.release()
            await flush.value
            let rows = try f.nightJournal.entriesConfirmed(groupId: f.group)
            #expect(rows.count == 1 && rows.first?.finalizationPlan == plan)
            let local = try await f.local.loadConfirmed()
            #expect(local.pollFinalizations.first?.phase == .eventCommitted)
            #expect(local.pollFinalizations.first?.cloudPending == true)
            #expect(transport.ordinaryBatchCount == 0)
        }
    }
}
