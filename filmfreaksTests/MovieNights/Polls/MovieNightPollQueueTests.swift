import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightPollQueueTests {
    @Test func oldACKAndDuplicateRecoveryCannotRemoveANewerCancellation() async throws {
        try await withPlanningFixture { f in
            let transport = PollQueueTestTransport()
            var acknowledgements: [Set<UUID>] = []
            let queue = makeQueue(f, transport: transport, onACK: { _, ids in acknowledgements.append(ids) })
            let poll = try PollSyncTestSupport.poll(group: f.group, actor: f.member.id)
            let first = PollSyncTestSupport.record(poll)
            #expect(queue.ensurePollsQueued([first]))
            let gate = SnapshotBuildTestGate()
            transport.afterSave = gate
            let flush = Task { await queue.flushNow() }
            try await dataSafetyEventually("Der kontrollierte Pollupload muss auf sein altes ACK warten.") { gate.isHolding }
            let cancellation = try PollSyncTestSupport.update(poll, cancel: true)
            #expect(queue.ensurePollsQueued([first, cancellation]))
            #expect(queue.ensurePollsQueued([first, cancellation]))
            let beforeACK = try f.nightJournal.entriesConfirmed(groupId: f.group)
            gate.release()
            await flush.value
            let afterACK = try f.nightJournal.entriesConfirmed(groupId: f.group)
            #expect(afterACK == beforeACK)
            #expect(acknowledgements.isEmpty)
            await queue.flushNow()
            let afterLatestACK = try f.nightJournal.entriesConfirmed(groupId: f.group)
            #expect(afterLatestACK.isEmpty)
            let expected = Set([first.id, cancellation.id])
            #expect(acknowledgements == [expected])
            #expect(transport.sent.count == 2)
            let last = try #require(transport.sent.last?.last?.poll)
            #expect(try last.status() == .cancelled)
        }
    }

    @Test func ownWithdrawalSurvivesAnOldUploadAndJournalRestart() async throws {
        try await withPlanningFixture { f in
            let transport = PollQueueTestTransport()
            let queue = makeQueue(f, transport: transport)
            let poll = try PollSyncTestSupport.poll(group: f.group, actor: f.member.id)
            let options = try poll.dateContent().options
            let first = try PollSyncTestSupport.ballot(poll: poll, member: f.member.id,
                answers: [.init(optionID: options[0].id, decision: .yes)])
            #expect(queue.ensurePollsQueued([first]))
            let gate = SnapshotBuildTestGate()
            transport.afterSave = gate
            let flush = Task { await queue.flushNow() }
            try await dataSafetyEventually("Die alte Stimmabgabe muss kontrolliert warten.") { gate.isHolding }
            let withdrawal = try PollSyncTestSupport.ballot(poll: poll, member: f.member.id,
                previous: first.ballot, answers: [])
            #expect(queue.ensurePollsQueued([first, withdrawal]))
            gate.release()
            await flush.value
            let restarted = makeQueue(f, transport: transport)
            restarted.restorePendingChangesFromJournal()
            await restarted.flushNow()
            let rows = try f.nightJournal.entriesConfirmed(groupId: f.group)
            #expect(rows.isEmpty)
            let lastRecord = try #require(transport.sent.last?.last)
            let content = try lastRecord.ballot?.dateContent(for: poll)
            #expect(content?.answers.isEmpty == true)
            let ids = transport.sent.last?.map(\.id)
            #expect(ids == [first.id, withdrawal.id])
        }
    }

    @Test func originalAuthorityAndACKStayRetiredAfterGroupRoundTrip() async throws {
        try await withPlanningFixture { f in
            let transport = PollQueueTestTransport()
            var acks = 0
            let queue = makeQueue(f, transport: transport, onACK: { _, _ in acks += 1 })
            let poll = try PollSyncTestSupport.poll(group: f.group, actor: f.member.id)
            #expect(queue.ensurePollsQueued([PollSyncTestSupport.record(poll)]))
            let gate = SnapshotBuildTestGate()
            transport.afterSave = gate
            let flush = Task { await queue.flushNow() }
            try await dataSafetyEventually("Die Originalautorität muss vor der Rückkehr entwertet werden.") { gate.isHolding }
            f.activate("completion-other")
            f.activate(f.group)
            gate.release()
            await flush.value
            let rows = try f.nightJournal.entriesConfirmed(groupId: f.group)
            #expect(rows.count == 1)
            #expect(acks == 0)
            #expect(queue.blockedPollOperations.count == 1)
        }
    }

    @Test func durableSourceTombstoneRevokesAnInFlightDeliveryAndItsACK() async throws {
        try await withPlanningFixture { f in
            let transport = PollQueueTestTransport()
            var acks = 0
            let queue = makeQueue(f, transport: transport, onACK: { _, _ in acks += 1 })
            let poll = try PollSyncTestSupport.poll(group: f.group, actor: f.member.id)
            var record = PollSyncTestSupport.record(poll)
            #expect(queue.ensurePollsQueued([record]))
            let gate = SnapshotBuildTestGate()
            transport.afterSave = gate
            let flush = Task { await queue.flushNow() }
            try await dataSafetyEventually("Der alte Upload muss vor dem gelesenen Tombstone warten.") { gate.isHolding }
            record.sourceRemoved = true
            #expect(queue.ensurePollsQueued([record]))
            gate.release()
            await flush.value
            await queue.flushNow()
            #expect(acks == 0)
            #expect(transport.attempts == 1)
            let rows = try f.nightJournal.entriesConfirmed(groupId: f.group)
            #expect(rows.first?.pollRecords?.first?.sourceRemoved == true)
        }
    }

    @Test func missingAdmissionDoesNotInferRights() async throws {
        try await withPlanningFixture { f in
            let transport = PollQueueTestTransport()
            let queue = makeQueue(f, transport: transport)
            let poll = try PollSyncTestSupport.poll(group: f.group, actor: f.member.id)
            let record = PollSyncTestSupport.record(poll)
            #expect(queue.ensurePollsQueued([record]))
            queue.pollAdmission = nil
            await queue.flushNow()
            #expect(transport.sent.isEmpty)
            #expect(queue.blockedPollOperations.count == 1)
            let rows = try f.nightJournal.entriesConfirmed(groupId: f.group)
            #expect(rows.count == 1)
        }
    }

    @Test func repeatedTransientPollFailuresStopAfterThreeAttemptsUntilAnExternalRetry() async throws {
        try await withPlanningFixture { f in
            let transport = PollQueueTestTransport()
            transport.failure = CocoaError(.fileReadUnknown)
            let queue = makeQueue(f, transport: transport)
            let poll = try PollSyncTestSupport.poll(group: f.group, actor: f.member.id)
            #expect(queue.ensurePollsQueued([PollSyncTestSupport.record(poll)]))
            for _ in 0..<5 { await queue.flushNow() }
            #expect(transport.attempts == 3)
            #expect(queue.blockedPollOperations.count == 1)
            let rows = try f.nightJournal.entriesConfirmed(groupId: f.group)
            #expect(rows.count == 1)
        }
    }

    @Test(arguments: [false, true]) func failedACKWriteOrReadBackDoesNotAcknowledgeTheSnapshotEarly(readBack: Bool) async throws {
        try await withPlanningFixture { f in
            let transport = PollQueueTestTransport()
            var acks = 0
            let queue = makeQueue(f, transport: transport, onACK: { _, _ in acks += 1 })
            let poll = try PollSyncTestSupport.poll(group: f.group, actor: f.member.id)
            #expect(queue.ensurePollsQueued([PollSyncTestSupport.record(poll)]))
            f.files.failWrite(MovieNightCloudDirtyJournal.fileName, readBack: readBack)
            await queue.flushNow()
            #expect(acks == 0)
            #expect(queue.pendingPollSaves.count == 1)
            f.files.reset()
            await queue.flushNow()
            #expect(acks == 1)
            #expect(queue.pendingPollSaves.isEmpty)
        }
    }

    @Test func equalOperationAndPollUUIDsInOtherGroupsKeepSeparateQueueAndACKOwnership() async throws {
        try await withPlanningFixture { f in
            let transport = PollQueueTestTransport()
            var ackGroups: [String] = []
            let queue = makeQueue(f, transport: transport, onACK: { group, _ in ackGroups.append(group) })
            let id = UUID(), operation = UUID()
            let a = try PollSyncTestSupport.poll(group: f.group, actor: f.member.id, id: id, operationID: operation)
            let b = try PollSyncTestSupport.poll(group: "completion-other", actor: f.member.id, id: id, operationID: operation)
            #expect(queue.ensurePollsQueued([PollSyncTestSupport.record(a), PollSyncTestSupport.record(b)]))
            #expect(queue.pendingPollSaves.count == 2)
            await queue.flushNow()
            #expect(ackGroups == [f.group])
            let rowsA = try f.nightJournal.entriesConfirmed(groupId: f.group)
            let rowsB = try f.nightJournal.entriesConfirmed(groupId: "completion-other")
            #expect(rowsA.isEmpty)
            #expect(rowsB.count == 1)
            let blocked = try #require(queue.blockedPollOperations.first)
            #expect(blocked.groupID == "completion-other")
            #expect(blocked.operationID == operation)
        }
    }

    private func makeQueue(_ f: CompletionWorkflowFixture, transport: PollQueueTestTransport,
                           onACK: @escaping (String, Set<UUID>) -> Void = { _, _ in }) -> MovieNightCloudSyncCoordinator {
        let queue = MovieNightCloudSyncCoordinator(cloudStore: transport, beginSync: {}, endSync: {},
            networkIsAvailable: { true }, pendingCountDidChange: { _, _ in }, batchDidSucceed: { _ in },
            batchDidFail: { _, _ in }, dirtyJournal: f.nightJournal, routingIsReady: { _ in true },
            automaticallySchedule: false, pollDidSync: onACK)
        queue.pollAdmission = { [weak f] records in
            guard let f, records.allSatisfy({ $0.actorID == f.users.selectedUser?.id && $0.groupID == f.group }) else {
                throw MovieNightPollError.invalidContext
            }
            let authority = f.planningAuthority()
            try await authority.verifyAccess()
            return authority
        }
        return queue
    }
}
