import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct FilmPollCreationBoundaryTests {
    @Test func currentTargetDateMustBeReviewedAgainBeforeTheSameDraftCanPublish() async throws {
        try await withPlanningFixture { f in
            FilmPollUISupport.addSecondMovie(f)
            let zone = try #require(TimeZone(secondsFromGMT: 0))
            let model = FilmPollUISupport.creation(f, eventID: f.event.id, timeZone: zone)
            FilmPollUISupport.prepare(model, f)
            let initialTitle = model.effectiveInvitation.title
            #expect(model.canSave)
            let newDate = f.event.proposedStart.addingTimeInterval(86_400)
            let change = MovieNightEventChange(baseline: f.event, proposedStart: newDate,
                requestedAt: PollTestSupport.now)
            let outcome = await f.nights.apply(change, authority: f.planningAuthority())
            #expect(outcome == .confirmed(change.operationID))
            #expect(model.currentEvent?.proposedStart == newDate)
            let revisedTitle = model.effectiveInvitation.title
            #expect(revisedTitle != initialTitle)
            #expect(!model.targetIsConfirmed && !model.canSave)
            #expect(model.draft.selectedMovieIDs == f.movies.backlogMovies.map(\.id))
            await model.save()
            let notPublished = try await f.local.loadConfirmed()
            #expect(notPublished.pollRecords.isEmpty)
            model.confirmTarget()
            #expect(model.targetIsConfirmed && model.canSave)
            await model.save()
            let saved = try await f.local.loadConfirmed()
            let poll = try #require(saved.pollsByGroup[f.group]?.first)
            #expect(poll.resultEventID == f.event.id)
            #expect(poll.title == revisedTitle)
            #expect(saved.eventsByGroup[f.group]?.first?.proposedStart == newDate)
            #expect(saved.pollRecords.count == 1)
        }
    }

    @Test func readBackFailureKeepsOneCreationAndExactCandidateSnapshotForRetry() async throws {
        try await withPlanningFixture { f in
            FilmPollUISupport.addSecondMovie(f)
            let model = FilmPollUISupport.creation(f, eventID: f.event.id)
            FilmPollUISupport.prepare(model, f)
            let input = model.draft
            f.files.failWrite("movieNights.json", readBack: true)
            await model.save()
            if case .storageFailure? = model.outcome {} else { Issue.record("Creation requires a successful read-back boundary.") }
            let original = try #require(model.submission)
            #expect(model.needsStorageRetry && model.canSave && !model.canEdit)
            model.edit { $0.invitation.title = "Must not replace an uncertain operation" }
            model.setInvitationEditing(true)
            #expect(!model.isEditingInvitation && original.targetPoll.title == model.effectiveInvitation.title)
            #expect(model.draft == input)
            await model.save()
            #expect(model.isComplete && model.submission == original)
            let saved = try await f.local.loadConfirmed()
            #expect(saved.pollRecords.count == 1 && saved.pollRecords.first?.command == original)
            #expect(saved.pollsByGroup[f.group]?.count == 1)
        }
    }

    @Test(arguments: ["candidate", "target", "profile", "group"])
    func finalAdmissionRechecksSourcesAndOriginalActivation(kind: String) async throws {
        try await withPlanningFixture { f in
            FilmPollUISupport.addSecondMovie(f)
            let model = FilmPollUISupport.creation(f, eventID: f.event.id)
            FilmPollUISupport.prepare(model, f)
            let input = model.draft
            let gate = SnapshotBuildTestGate()
            f.control.accessGate = gate
            let task = Task { await model.save() }
            try await dataSafetyEventually("Film creation waits at its original admission.") { gate.isHolding }
            #expect(model.isSaving && !model.canSave)
            await model.save()
            switch kind {
            case "candidate": f.movies.backlogMovies = [f.backlog]
            case "target": f.nights.eventsByGroup[f.group] = []
            case "profile":
                f.users.selectedUser = f.namesake
                f.users.selectedUser = f.member
            default:
                f.activate("completion-other")
                f.activate(f.group)
            }
            gate.release()
            await task.value
            #expect(!model.isComplete)
            var retainedInput = input
            if kind == "candidate" || kind == "group" { retainedInput.confirmsCandidates = false }
            #expect(model.draft == retainedInput)
            let saved = try await f.local.loadConfirmed()
            #expect(saved.pollsByGroup[f.group]?.isEmpty ?? true)
            #expect(saved.pollRecords.isEmpty)
        }
    }

    @Test func removedThenRestoredTargetDoesNotSilentlyRestoreDraftPublicationRights() async throws {
        try await withPlanningFixture { f in
            FilmPollUISupport.addSecondMovie(f)
            let model = FilmPollUISupport.creation(f, eventID: f.event.id)
            FilmPollUISupport.prepare(model, f)
            f.nights.eventsByGroup[f.group] = []
            f.nights.eventsByGroup[f.group] = [f.event]
            model.confirmTarget()
            #expect(model.targetWasInvalidated && !model.targetIsConfirmed && !model.canSave)
            #expect(model.currentEvent == f.event)
            await model.save()
            let saved = try await f.local.loadConfirmed()
            #expect(saved.pollRecords.isEmpty)
        }
    }
}
