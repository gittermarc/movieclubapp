import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightPlanningCompletionRaceTests {
    @Test func runningAndAcceptedCompletionIntentBlockEditsAndAnswersBeforeAnyEventCompletionWrite() async throws {
        try await withPlanningFixture { f in
            f.control.holdAt = .intent
            let request = try f.request()
            let task = Task { await f.coordinator.complete(request) }
            try await dataSafetyEventually("Abschluss muss nach haltbarer Annahme pausieren.") { f.control.stepGate.isHolding }
            let patch = MovieNightEventChange(baseline: f.event, note: .set("Zu spät"))
            let edit = await f.nights.apply(patch, authority: f.planningAuthority())
            let answer = await f.nights.answer(try f.answerChange(.accepted), authority: f.planningAuthority())
            guard case .conflict = edit, case .conflict = answer else {
                f.control.stepGate.release()
                _ = await task.value
                Issue.record("Eine angenommene Abschlussabsicht sperrt Planungswrites.")
                return
            }
            let persisted = try await f.local.loadConfirmed()
            #expect(persisted.planningRecords.isEmpty)
            f.control.stepGate.release()
            let finished = await task.value
            #expect(finished.status == .locallyComplete)
        }
    }

    @Test func planningAdmissionAndCompletionCannotPassEachOtherBeforeIntentAcceptance() async throws {
        try await withPlanningFixture { f in
            let completion = try f.request()
            let gate = SnapshotBuildTestGate()
            f.control.accessGate = gate
            let patch = MovieNightEventChange(baseline: f.event, note: .set("Neue Planung"))
            let edit = Task { await f.nights.apply(patch, authority: f.planningAuthority()) }
            try await dataSafetyEventually("Planungszulassung muss kontrolliert warten.") { gate.isHolding }
            let blocked = await f.coordinator.complete(completion)
            #expect(blocked.status == .conflict)
            let completionEntries = try f.journal.entries()
            #expect(completionEntries.isEmpty)
            gate.release()
            let editResult = await edit.value
            let expectedEditResult: MovieNightPlanningOutcome = .confirmed(patch.operationID)
            #expect(editResult == expectedEditResult)
            #expect(f.movies.movies == [f.watched])
            #expect(f.movies.backlogMovies == [f.backlog])
        }
    }

    @Test func pausedAcceptedIntentAfterRestartStillBlocksPlanning() async throws {
        try await withPlanningFixture { f in
            f.control.stopAfter = .intent
            let completion = try f.request()
            let partial = await f.coordinator.complete(completion)
            #expect(partial.status == .recoverableFailure)
            await f.restart()
            let patch = MovieNightEventChange(baseline: f.event, note: .set("Nicht am Abschluss vorbei"))
            let edit = await f.nights.apply(patch, authority: f.planningAuthority())
            guard case .conflict = edit else { Issue.record("Auch ein angenommener pausierter Abschluss sperrt."); return }
            let persisted = try await f.local.loadConfirmed()
            #expect(persisted.planningRecords.isEmpty)
        }
    }

    @Test func unreadableCompletionIntentJournalCannotBeTreatedAsNoRunningCompletion() async throws {
        try await withPlanningFixture { f in
            let bytes = Data("unreadable workflow".utf8)
            try bytes.write(to: f.journal.fileURL)
            let patch = MovieNightEventChange(baseline: f.event, note: .set("Nicht zulassen"))
            let result = await f.nights.apply(patch, authority: f.planningAuthority())
            guard case .storageFailure = result else { Issue.record("Ungeklärte Abschlussabsichten sperren Änderungen."); return }
            let journalBytes = try Data(contentsOf: f.journal.fileURL)
            #expect(journalBytes == bytes)
            let persisted = try await f.local.loadConfirmed()
            #expect(persisted.planningRecords.isEmpty)
        }
    }

    @Test func cloudCompletionWinsOverPendingPlanningAndItsFullPayloadIsRetained() async throws {
        try await withPlanningFixture { f in
            let patch = MovieNightEventChange(baseline: f.event, proposedStart: f.event.proposedStart.addingTimeInterval(1_000))
            _ = await f.nights.apply(patch, authority: f.planningAuthority())
            var records = f.nights.planningRecords
            records[0].cloudPending = true
            f.nights.planningRecords = records
            let completed = try CompletionTestData.completed(f.event)
            let raw = completed.completionPayload
            let mergedCompletion = f.nights.mergeEvents([completed], deleted: [], groupId: f.group)
            #expect(mergedCompletion)
            f.nights.overlayPendingPlanning(groupID: f.group)
            let actual = try f.currentPlanningEvent()
            #expect(actual.completionPayload == raw)
            #expect(actual.proposedStart == completed.proposedStart)
            let denied = await f.nights.apply(MovieNightEventChange(baseline: actual, note: .set("Gesperrt")), authority: f.planningAuthority())
            guard case .conflict = denied else { Issue.record("Ein Abschluss darf nicht mutiert werden."); return }
            let eventAfterConflict = try f.currentPlanningEvent()
            #expect(eventAfterConflict.completionPayload == raw)
        }
    }
}
