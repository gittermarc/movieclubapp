import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct FilmPollBallotBoundaryTests {
    @Test func failedReadBackKeepsOneExactCommandAndRetryConfirmsTheSameRevision() async throws {
        try await withPlanningFixture { f in
            let poll = try await FilmPollTestSupport.seed(f)
            let model = FilmPollUISupport.ballot(poll, f)
            let options = try poll.filmContent().options
            model.toggleFavorite(options[0].id)
            f.files.failWrite("movieNights.json", readBack: true)
            let failed = await model.save()
            if case .storageFailure? = failed {} else { Issue.record("Read-back failure must not be reported as a commit.") }
            let original = try #require(model.submission)
            #expect(model.needsStorageRetry && model.canSave && !model.canEdit)
            model.toggleFavorite(options[1].id)
            #expect(model.favoriteOptionIDs == [options[0].id])
            let accepted = await model.save()
            #expect(accepted == .confirmed(original.id))
            #expect(!model.needsStorageRetry && !model.hasChanges)
            let snapshot = try await f.local.loadConfirmed()
            #expect(snapshot.pollRecords.filter { $0.id == original.id }.count == 1)
            #expect(snapshot.pollBallotsByGroup[f.group]?.first?.revision == original.id)
            #expect(snapshot.pollRecords.count == 2)
        }
    }

    @Test(arguments: ["group", "profile"])
    func originalAdmissionCannotSurviveARoundTripOrDoubleTap(kind: String) async throws {
        try await withPlanningFixture { f in
            let poll = try await FilmPollTestSupport.seed(f)
            let model = FilmPollUISupport.ballot(poll, f)
            let option = try poll.filmContent().options[0]
            model.toggleFavorite(option.id)
            let gate = SnapshotBuildTestGate()
            f.control.accessGate = gate
            let task = Task { await model.save() }
            try await dataSafetyEventually("Film ballot waits on its original controlled admission.") { gate.isHolding }
            #expect(model.isSaving && !model.canSave)
            #expect(await model.save() == nil)
            if kind == "group" {
                f.activate("completion-other")
                f.activate(f.group)
            } else {
                f.users.selectedUser = f.namesake
                f.users.selectedUser = f.member
            }
            gate.release()
            _ = await task.value
            #expect(!model.isCurrent && !model.canSave && !model.canEdit)
            #expect(model.favoriteOptionIDs == [option.id])
            let snapshot = try await f.local.loadConfirmed()
            #expect(snapshot.pollBallotsByGroup[f.group]?.isEmpty ?? true)
            #expect(snapshot.pollRecords.count == 1)
        }
    }

    @Test(arguments: ["cancelled", "completed", "removed"])
    func changedTargetDuringAdmissionCannotPublishALateBallot(kind: String) async throws {
        try await withPlanningFixture { f in
            let poll = try await FilmPollTestSupport.seed(f)
            let model = FilmPollUISupport.ballot(poll, f)
            let option = try poll.filmContent().options[0]
            model.toggleFavorite(option.id)
            let gate = SnapshotBuildTestGate()
            f.control.accessGate = gate
            let task = Task { await model.save() }
            try await dataSafetyEventually("Film ballot waits before a target lifecycle change.") { gate.isHolding }
            switch kind {
            case "cancelled":
                var cancelled = f.event
                cancelled.status = .cancelled
                f.nights.eventsByGroup[f.group] = [cancelled]
            case "completed":
                let completed = try CompletionTestData.completed(f.event)
                f.nights.eventsByGroup[f.group] = [completed]
            default:
                f.nights.eventsByGroup[f.group] = []
            }
            gate.release()
            _ = await task.value
            #expect(!model.canSave && !model.canEdit)
            #expect(model.currentPoll?.id == poll.id)
            #expect(model.favoriteOptionIDs == [option.id])
            let snapshot = try await f.local.loadConfirmed()
            #expect(snapshot.pollBallotsByGroup[f.group]?.isEmpty ?? true)
            #expect(snapshot.pollsByGroup[f.group] == [poll])
            #expect(snapshot.pollRecords.count == 1)
        }
    }

    @Test func confirmedPermissionLossDoesNotDiscardInputOrReauthorizeTheSession() async throws {
        try await withPlanningFixture { f in
            let poll = try await FilmPollTestSupport.seed(f)
            let model = FilmPollUISupport.ballot(poll, f)
            let option = try poll.filmContent().options[0]
            model.toggleFavorite(option.id)
            f.control.accessError = MovieNightPlanningError.permissionDenied
            #expect(await model.save() == .permissionDenied)
            f.control.accessError = nil
            #expect(!model.canEdit && !model.canSave)
            #expect(model.favoriteOptionIDs == [option.id])
            let snapshot = try await f.local.loadConfirmed()
            #expect(snapshot.pollBallotsByGroup[f.group]?.isEmpty ?? true)
            #expect(snapshot.pollRecords.count == 1)
        }
    }
}
