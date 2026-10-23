import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightPlanningRecoveryTests {
    @Test func aSnapshotReceiptRepairsAnOutboxFailureAfterRestartUnderFreshRights() async throws {
        try await withPlanningFixture { f in
            let transport = PlanningCloudTransport()
            try await transport.seed(f.event)
            _ = installPlanningTestQueue(f, transport: transport)
            f.files.failWrite("movie_night_cloud_dirty_journal.json")
            let first = MovieNightEventChange(baseline: f.event, note: .set("Nach Neustart"))
            let result = await f.nights.apply(first, authority: f.planningAuthority())
            let expectedResult: MovieNightPlanningOutcome = .acceptedPendingSync(first.operationID)
            #expect(result == expectedResult)
            let entriesAfterFailure = try f.nightJournal.entriesConfirmed(groupId: f.group)
            #expect(entriesAfterFailure.isEmpty)
            let receipt = try await f.local.loadConfirmed()
            #expect(receipt.planningRecords.first?.cloudPending == true)
            let oldContext = f.movies.ratingWriteContext
            f.activate("completion-other")
            f.activate(f.group)
            #expect(f.movies.ratingWriteContext != oldContext)
            let restored = MovieNightStore(useCloud: false, persistence: f.local, defaults: f.resources.defaults)
            restored.activate(context: f.movies.ratingWriteContext)
            await restored.initialLoadTask?.value
            let queue = installPlanningTestQueue(f, transport: transport, target: restored)
            restored.restorePlanningSeeds(try await f.local.loadConfirmed())
            let pending = try f.nightJournal.entriesConfirmed(groupId: f.group)
            #expect(pending.first?.planningRecords?.first?.id == first.operationID)
            await queue.flushNow()
            await restored.flushPendingPersistence()
            let entriesAfterSync = try f.nightJournal.entriesConfirmed(groupId: f.group)
            #expect(entriesAfterSync.isEmpty)
            let snapshotAfterSync = try await f.local.loadConfirmed()
            #expect(snapshotAfterSync.planningRecords.first?.cloudPending == false)
            #expect(transport.planningSaves == 1)
        }
    }

    @Test func journalACKFailureKeepsTheTokenAndRetryReadConfirmsTheSameCloudPatch() async throws {
        try await withPlanningFixture { f in
            let transport = PlanningCloudTransport()
            try await transport.seed(f.event)
            let queue = installPlanningTestQueue(f, transport: transport)
            let change = MovieNightEventChange(baseline: f.event, note: .set("ACK-Prüfung"))
            _ = await f.nights.apply(change, authority: f.planningAuthority())
            let before = try f.nightJournal.entriesConfirmed(groupId: f.group)
            f.files.failWrite("movie_night_cloud_dirty_journal.json")
            await queue.flushNow()
            let entriesAfterFailure = try f.nightJournal.entriesConfirmed(groupId: f.group)
            #expect(entriesAfterFailure == before)
            let snapshotAfterFailure = try await f.local.loadConfirmed()
            #expect(snapshotAfterFailure.planningRecords.first?.cloudPending == true)
            await queue.flushNow()
            await f.nights.flushPendingPersistence()
            let entriesAfterSync = try f.nightJournal.entriesConfirmed(groupId: f.group)
            #expect(entriesAfterSync.isEmpty)
            let snapshotAfterSync = try await f.local.loadConfirmed()
            #expect(snapshotAfterSync.planningRecords.first?.cloudPending == false)
        }
    }

    @Test func changedProfileDuringCloudAwaitCannotAcknowledgeOrClearTheOriginalReceipt() async throws {
        try await withPlanningFixture { f in
            let transport = PlanningCloudTransport()
            try await transport.seed(f.event)
            let queue = installPlanningTestQueue(f, transport: transport)
            let change = MovieNightEventChange(baseline: f.event, note: .set("Ursprünglicher Auftrag"))
            _ = await f.nights.apply(change, authority: f.planningAuthority())
            let before = try f.nightJournal.entriesConfirmed(groupId: f.group)
            let gate = SnapshotBuildTestGate()
            transport.afterEvent = gate
            let flush = Task { await queue.flushNow() }
            try await dataSafetyEventually("Cloudantwort muss nach dem Save kontrolliert warten.") { gate.isHolding }
            f.users.selectedUser = f.namesake
            f.users.selectedUser = f.member
            gate.release()
            await flush.value
            let entriesAfterProfileChange = try f.nightJournal.entriesConfirmed(groupId: f.group)
            #expect(entriesAfterProfileChange == before)
            let snapshotAfterProfileChange = try await f.local.loadConfirmed()
            #expect(snapshotAfterProfileChange.planningRecords.first?.cloudPending == true)
            #expect(f.nights.lastCloudSyncAtByGroup[f.group] == nil)
        }
    }

    @Test func corruptedJournalDoesNotAcquireMutatingFallbackRights() async throws {
        try await withPlanningFixture { f in
            let transport = PlanningCloudTransport()
            _ = installPlanningTestQueue(f, transport: transport)
            let url = GroupScopedStorage.movieNightCloudDirtyJournalURL(root: f.resources.rootURL, groupId: f.group)
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            let corrupt = Data("unreadable journal".utf8)
            try corrupt.write(to: url)
            let change = MovieNightEventChange(baseline: f.event, note: .set("Nur lokal angenommen"))
            let result = await f.nights.apply(change, authority: f.planningAuthority())
            let expectedResult: MovieNightPlanningOutcome = .acceptedPendingSync(change.operationID)
            #expect(result == expectedResult)
            let journalBytesAfterAcceptance = try Data(contentsOf: url)
            #expect(journalBytesAfterAcceptance == corrupt)
            let persisted = try await f.local.loadConfirmed()
            #expect(persisted.planningRecords.first?.id == change.operationID)
            #expect(transport.planningSaves == 0)
        }
    }
}
