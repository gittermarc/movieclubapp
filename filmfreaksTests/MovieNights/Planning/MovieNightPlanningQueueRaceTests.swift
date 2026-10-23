import CloudKit
import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightPlanningQueueRaceTests {
    @Test func editingAnUnsentFreshProposalUsesOnlyItsDurableCreationEvidence() async throws {
        try await withPlanningFixture { f in
            let transport = PlanningCloudTransport()
            let queue = installPlanningTestQueue(f, transport: transport)
            let event = f.nights.proposeEvent(groupId: f.group, proposedStart: f.control.instant,
                proposerUserId: f.member.id, proposerName: f.member.name)
            let edit = MovieNightEventChange(baseline: event, note: .set("Schon vor dem ersten Versand"))
            let editResult = await f.nights.apply(edit, authority: f.planningAuthority())
            let expectedEditResult: MovieNightPlanningOutcome = .acceptedPendingSync(edit.operationID)
            #expect(editResult == expectedEditResult)
            let entries = try f.nightJournal.entriesConfirmed(groupId: f.group)
            let eventEntry = entries.first(where: { $0.recordType == .event })
            let pending = try #require(eventEntry)
            #expect(pending.planningCreation?.id == event.id)
            await queue.flushNow()
            await f.nights.flushPendingPersistence()
            let key = MovieNightEventQueueKey(groupId: f.group, eventId: event.id)
            #expect(transport.records[key]?.stored?["note"] as? String == "Schon vor dem ersten Versand")
            let entriesAfterSync = try f.nightJournal.entriesConfirmed(groupId: f.group)
            #expect(entriesAfterSync.isEmpty)
        }
    }

    @Test func twoQuickEditsKeepOrderedBaselinesAcrossAnOldACKAndSendOnlyTheIntendedPatches() async throws {
        try await withPlanningFixture { f in
            let transport = PlanningCloudTransport()
            try await transport.seed(f.event)
            let queue = installPlanningTestQueue(f, transport: transport)
            let first = MovieNightEventChange(baseline: f.event, proposedStart: f.event.proposedStart.addingTimeInterval(3_600))
            let firstResult = await f.nights.apply(first, authority: f.planningAuthority())
            let expectedFirstResult: MovieNightPlanningOutcome = .acceptedPendingSync(first.operationID)
            #expect(firstResult == expectedFirstResult)
            let gate = SnapshotBuildTestGate()
            transport.afterEvent = gate
            let flush = Task { await queue.flushNow() }
            try await dataSafetyEventually("Erstes Cloud-ACK muss kontrolliert warten.") { gate.isHolding }
            let second = MovieNightEventChange(baseline: try f.currentPlanningEvent(), note: .set("Nach erster Annahme"))
            let secondResult = await f.nights.apply(second, authority: f.planningAuthority())
            let expectedSecondResult: MovieNightPlanningOutcome = .acceptedPendingSync(second.operationID)
            #expect(secondResult == expectedSecondResult)
            let entriesAfterSecondEdit = try f.nightJournal.entriesConfirmed(groupId: f.group)
            let entry = try #require(entriesAfterSecondEdit.first)
            let queuedOperationIDs = entry.planningRecords?.map(\.id)
            #expect(queuedOperationIDs == [first.operationID, second.operationID])
            gate.release()
            await flush.value
            let afterOldACK = try f.nightJournal.entriesConfirmed(groupId: f.group)
            #expect(afterOldACK.first?.token == entry.token)
            let snapshotAfterOldACK = try await f.local.loadConfirmed()
            let allRecordsRemainPending = snapshotAfterOldACK.planningRecords.allSatisfy(\.cloudPending)
            #expect(allRecordsRemainPending)
            await queue.flushNow()
            await f.nights.flushPendingPersistence()
            let entriesAfterSync = try f.nightJournal.entriesConfirmed(groupId: f.group)
            #expect(entriesAfterSync.isEmpty)
            let snapshot = try await f.local.loadConfirmed()
            let pendingFlagsAfterSync = snapshot.planningRecords.map(\.cloudPending)
            #expect(pendingFlagsAfterSync == [false, false])
            let key = MovieNightEventQueueKey(groupId: f.group, eventId: f.event.id)
            let record = try #require(transport.records[key]?.stored)
            let actual = try MovieNightPlanningRecordCodec.event(record, groupID: f.group)
            let expected = try f.currentPlanningEvent()
            let matchesExpected = try MovieNightEventChange.matches(actual, expected)
            #expect(matchesExpected)
            #expect(transport.activities.count == 2)
        }
    }

    @Test func aLateAnswerRemainsBoundToItsOldTermAfterAnEventEdit() async throws {
        try await withPlanningFixture { f in
            let transport = PlanningCloudTransport()
            try await transport.seed(f.event)
            let queue = installPlanningTestQueue(f, transport: transport)
            let answer = try f.answerChange(.accepted)
            _ = await f.nights.answer(answer, authority: f.planningAuthority())
            let gate = SnapshotBuildTestGate()
            transport.afterResponse = gate
            let flush = Task { await queue.flushNow() }
            try await dataSafetyEventually("Antwort-ACK muss vor der Terminänderung warten.") { gate.isHolding }
            let move = MovieNightEventChange(baseline: f.event, proposedStart: f.event.proposedStart.addingTimeInterval(86_400))
            _ = await f.nights.apply(move, authority: f.planningAuthority())
            gate.release()
            await flush.value
            await queue.flushNow()
            await f.nights.flushPendingPersistence()
            let old = try #require(transport.responses.values.first)
            let current = try f.currentPlanningEvent()
            #expect(old.answerContextPayload != nil)
            let oldAnswerProjection = MovieNightEffectiveResponses.project(event: current, response: old)
            #expect(oldAnswerProjection.validity == .needsAnswer)
            let counts = MovieNightEffectiveResponses.counts(event: current,
                responses: f.nights.responses(for: f.group, eventId: f.event.id), members: [f.member.id, f.namesake.id])
            #expect(counts.accepted == 0)
            #expect(counts.open == 2)
        }
    }

    @Test func anOldResponseACKCannotRemoveANewerOwnAnswerOrChangeItsBinding() async throws {
        try await withPlanningFixture { f in
            let transport = PlanningCloudTransport()
            let queue = installPlanningTestQueue(f, transport: transport)
            let first = try f.answerChange(.accepted)
            _ = await f.nights.answer(first, authority: f.planningAuthority())
            let gate = SnapshotBuildTestGate()
            transport.afterResponse = gate
            let flush = Task { await queue.flushNow() }
            try await dataSafetyEventually("Alte Antwort muss ihr ACK verzögern.") { gate.isHolding }
            let second = try f.answerChange(.declined)
            _ = await f.nights.answer(second, authority: f.planningAuthority())
            let entriesAfterSecondAnswer = try f.nightJournal.entriesConfirmed(groupId: f.group)
            let entry = try #require(entriesAfterSecondAnswer.first)
            let payload = entry.response?.answerContextPayload
            gate.release()
            await flush.value
            let entriesAfterOldACK = try f.nightJournal.entriesConfirmed(groupId: f.group)
            #expect(entriesAfterOldACK.first?.token == entry.token)
            await queue.flushNow()
            await f.nights.flushPendingPersistence()
            #expect(transport.responses.values.first?.answerContextPayload == payload)
            #expect(transport.responses.values.first?.decision == .declined)
            let entriesAfterSync = try f.nightJournal.entriesConfirmed(groupId: f.group)
            #expect(entriesAfterSync.isEmpty)
            let persisted = try await f.local.loadConfirmed()
            let pendingFlagsAfterResponseSync = persisted.planningRecords.map(\.cloudPending)
            #expect(pendingFlagsAfterResponseSync == [false, false])
        }
    }
}
