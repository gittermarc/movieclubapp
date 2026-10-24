import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightEditFailureTests {
    @Test func deniedActualWriteAccessKeepsInputAndNeverClaimsLocalAcceptance() async throws {
        try await withMovieNightEditFixture { f in
            let form = try f.editForm()
            form.edit { $0.note = "Keine lokale Ersatzberechtigung" }
            f.control.accessError = MovieNightPlanningError.permissionDenied
            let result = await form.save()
            #expect(result == .permissionDenied)
            #expect(!form.isComplete && form.draft.note == "Keine lokale Ersatzberechtigung")
            let saved = try await f.local.loadConfirmed()
            #expect(saved.planningRecords.isEmpty)
        }
    }

    @Test(arguments: [false, true])
    func writeOrReadbackFailureRetainsInputAndRetriesTheSameOperation(readBack: Bool) async throws {
        try await withMovieNightEditFixture { f in
            let form = try f.editForm()
            form.edit { $0.note = "Meine erhaltene Eingabe" }
            f.files.failWrite("movieNights.json", readBack: readBack)
            let failed = await form.save()
            guard case .storageFailure? = failed else { Issue.record("Kein Erfolg ohne bestätigte Dateigrenze."); return }
            let operation = try #require(form.submission)
            #expect(!form.isComplete && form.needsStorageRetry)
            #expect(form.draft.note == "Meine erhaltene Eingabe")
            #expect(!form.canEdit && form.canSave)
            form.edit { $0.note = "Darf den ungeklärten Auftrag nicht ersetzen" }
            #expect(form.draft.note == "Meine erhaltene Eingabe")
            let result = await form.save()
            let expected: MovieNightPlanningOutcome? = .confirmed(operation.operationID)
            #expect(result == expected)
            #expect(form.submission == operation)
            let saved = try await f.local.loadConfirmed()
            #expect(saved.planningRecords.count == 1)
            #expect(saved.activityByGroup[f.group]?.count == 1)
            let third = await form.save()
            #expect(third == nil)
        }
    }

    @Test func doubleTapDuringAdmissionSharesTheOneOriginalCommand() async throws {
        try await withMovieNightEditFixture { f in
            let form = try f.editForm()
            form.edit { $0.note = "Eine Operation" }
            let gate = SnapshotBuildTestGate()
            f.control.accessGate = gate
            let first = Task { await form.save() }
            try await dataSafetyEventually("Editor wartet an der vorhandenen Zulassung.") { gate.isHolding }
            let command = try #require(form.submission)
            let second = await form.save()
            #expect(second == nil && form.submission == command)
            #expect(form.isSaving && !form.canEdit)
            gate.release()
            let result = await first.value
            let expected: MovieNightPlanningOutcome? = .confirmed(command.operationID)
            #expect(result == expected)
            let saved = try await f.local.loadConfirmed()
            #expect(saved.planningRecords.count == 1 && saved.activityByGroup[f.group]?.count == 1)
        }
    }

    @Test func durableLocalAcceptanceWithACloudQueueIsPendingAndSurvivesRestart() async throws {
        try await withMovieNightEditFixture(cloudQueues: true) { f in
            let form = try f.editForm()
            form.edit { $0.note = "Offline dauerhaft" }
            let result = await form.save()
            let operation = try #require(form.submission)
            let expected: MovieNightPlanningOutcome? = .acceptedPendingSync(operation.operationID)
            #expect(result == expected)
            #expect(form.isComplete && form.message?.contains("Synchronisierung ausstehend") == true)
            let entries = try f.nightJournal.entriesConfirmed(groupId: f.group)
            let containsJournalOperation = MovieNightEditActivityTestLookup.journalContainsOperation(operation.operationID, in: entries)
            #expect(containsJournalOperation)
            await f.restart()
            let current = try f.currentPlanningEvent()
            #expect(current.note == "Offline dauerhaft")
            let containsPendingOperation = MovieNightEditActivityTestLookup.containsPendingOperation(operation.operationID,
                in: f.nights.planningRecords)
            #expect(containsPendingOperation)
            let history = MovieNightEditActivityTestLookup.activities(for: operation.operationID,
                in: f.nights.activityEvents(for: f.group))
            #expect(history.count == 1 && history.first?.editDetails?.changedNote == true)
        }
    }
}
