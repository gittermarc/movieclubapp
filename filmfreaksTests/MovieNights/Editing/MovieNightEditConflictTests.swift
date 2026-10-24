import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightEditConflictTests {
    @Test func anotherWindowCannotRebaseTheFormUntilTheCurrentValuesAreExplicitlyReviewed() async throws {
        try await withMovieNightEditFixture { f in
            let first = try f.editForm()
            let second = try f.editForm()
            first.edit { $0.note = "Fremde Änderung" }
            second.edit { $0.start = f.event.proposedStart.addingTimeInterval(600) }
            _ = await first.save()
            #expect(second.requiresReview && !second.canSave)
            #expect(second.baseline == f.event)
            #expect(second.draft.note == (f.event.note ?? ""))
            #expect(second.latest?.note == "Fremde Änderung")
            let declined = await second.save()
            #expect(declined == nil)
            #expect(second.canReview)
            second.reviewLatest()
            #expect(second.draft.note == "Fremde Änderung")
            #expect(second.baseline.note == "Fremde Änderung" && second.canSave)
            _ = await second.save()
            let current = try f.currentPlanningEvent()
            #expect(current.note == "Fremde Änderung")
            #expect(current.proposedStart == f.event.proposedStart.addingTimeInterval(600))
            let saved = try await f.local.loadConfirmed()
            #expect(saved.planningRecords.count == 2)
        }
    }

    @Test func foreignEditWhileAdmissionWaitsKeepsInputAndRequiresAnExplicitReview() async throws {
        try await withMovieNightEditFixture { f in
            let form = try f.editForm()
            form.edit { $0.note = "Meine Eingabe" }
            let gate = SnapshotBuildTestGate()
            f.control.accessGate = gate
            let save = Task { await form.save() }
            try await dataSafetyEventually("Save muss vor dem Commit warten.") { gate.isHolding }
            var foreign = f.event
            foreign.note = "Serverstand"
            f.nights.eventsByGroup[f.group] = [foreign]
            gate.release()
            let result = await save.value
            guard case .conflict? = result else { Issue.record("Fremder Stand muss einen Konflikt erzeugen."); return }
            #expect(form.draft.note == "Meine Eingabe" && form.requiresReview)
            #expect(form.latest?.note == "Serverstand")
            let saved = try await f.local.loadConfirmed()
            #expect(saved.planningRecords.isEmpty)
            try await f.seedEditEvent(foreign)
            form.reviewLatest()
            #expect(form.canSave)
            _ = await form.save()
            #expect(form.isComplete)
        }
    }

    @Test func removingThenReinsertingTheSameEventDoesNotRestoreOldSourceRights() async throws {
        try await withMovieNightEditFixture { f in
            let form = try f.editForm()
            form.edit { $0.note = "Ursprüngliche Rechte" }
            f.nights.eventsByGroup[f.group] = []
            f.nights.eventsByGroup[f.group] = [f.event]
            #expect(form.requiresReview && !form.canSave)
            #expect(form.draft.note == "Ursprüngliche Rechte")
            let unchanged = try await f.local.loadConfirmed()
            #expect(unchanged.planningRecords.isEmpty)
        }
    }

    @Test func acceptedCompletionAndUnreadableIntentJournalBlockAnAlreadyOpenEditor() async throws {
        try await withMovieNightEditFixture { f in
            let form = try f.editForm()
            form.edit { $0.note = "Bleibt im Formular" }
            f.control.holdAt = .intent
            let request = try f.request()
            let completion = Task { await f.coordinator.complete(request) }
            try await dataSafetyEventually("Abschlussabsicht ist haltbar angenommen.") { f.control.stepGate.isHolding }
            #expect(!form.canSave && form.currentIssue != nil)
            let result = await form.save()
            #expect(result == nil && form.draft.note == "Bleibt im Formular")
            f.control.stepGate.release()
            let finished = await completion.value
            #expect(finished.isLocallyComplete)
            #expect(!form.canReview && !form.canSave)
            let saved = try await f.local.loadConfirmed()
            #expect(saved.planningRecords.isEmpty)
        }
        try await withMovieNightEditFixture { f in
            let form = try f.editForm()
            form.edit { $0.note = "Nicht über unlesbare Absicht schreiben" }
            try Data("unreadable".utf8).write(to: f.journal.fileURL)
            let result = await form.save()
            guard case .storageFailure? = result else { Issue.record("Ein unlesbares Journal darf keine Freigabe erteilen."); return }
            #expect(!form.isComplete && form.draft.note == "Nicht über unlesbare Absicht schreiben")
            let saved = try await f.local.loadConfirmed()
            #expect(saved.planningRecords.isEmpty)
        }
    }
}
