import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightSchedulingFormTests {
    @Test func openingAndAbandoningOnlyReadTheExistingOwners() async throws {
        try await withMovieNightEditFixture { f in
            let url = await f.local.fileURLForTesting()
            let before = try Data(contentsOf: url)
            let form = try f.schedulingForm()
            #expect(form.canSave && !form.isComplete && form.submission == nil)
            #expect(form.responseSummary == "0 dabei · 0 abgesagt · 2 offen")
            #expect(form.explanation.contains("Niemandem wird stellvertretend zugesagt"))
            #expect(try Data(contentsOf: url) == before)
            #expect(try f.journal.entries().isEmpty)
            #expect(f.movies.movies == [f.watched] && f.movies.backlogMovies == [f.backlog])
        }
    }

    @Test(arguments: [false, true])
    func releaseExplainsAndUsesTheAutomaticResultWithoutChangingAnswers(unanimous: Bool) async throws {
        try await withMovieNightEditFixture { f in
            let first = try PlanningTestSupport.bound(.accepted, event: f.event, userID: f.member.id)
            let second = try PlanningTestSupport.bound(unanimous ? .accepted : .declined,
                event: f.event, userID: f.namesake.id)
            f.nights.responsesByGroup[f.group] = [first, second]
            f.nights.persist()
            await f.nights.flushPendingPersistence()
            let seeded = try await f.local.loadConfirmed()
            let originalResponses = seeded.responsesByGroup[f.group]
            let establish = try f.schedulingForm()
            let establishedResult = await establish.save()
            #expect(establishedResult != nil && establish.isComplete)
            let established = try f.currentPlanningEvent()
            #expect(established.hasExplicitScheduling && established.status == .scheduled)
            let release = try f.schedulingForm(release: true)
            #expect(release.explanation.contains("einstimmigen Zusagen"))
            let result = await release.save()
            #expect(result != nil && release.isComplete)
            let released = try f.currentPlanningEvent()
            let expected: MovieNightEvent.Status = unanimous ? .scheduled : .open
            #expect(!released.hasExplicitScheduling && released.status == expected)
            let saved = try await f.local.loadConfirmed()
            #expect(saved.responsesByGroup[f.group] == originalResponses)
            #expect(saved.planningRecords.count == 2)
            #expect(f.movies.movies.first?.watchedDate == nil)
        }
    }

    @Test(arguments: [false, true])
    func ambiguousDiskFailuresRetryTheOriginalAuthorityAndCommand(readBack: Bool) async throws {
        try await withMovieNightEditFixture { f in
            let form = try f.schedulingForm()
            f.files.failWrite("movieNights.json", readBack: readBack)
            let failure = await form.save()
            guard case .storageFailure? = failure else {
                Issue.record("Eine fehlgeschlagene bestätigte Speichergrenze darf keinen Erfolg melden.")
                return
            }
            let original = try #require(form.submission)
            let authority = form.authority
            #expect(form.needsStorageRetry && form.canSave && !form.isComplete)
            let retry = await form.save()
            let expected: MovieNightPlanningOutcome? = .confirmed(original.operationID)
            #expect(retry == expected && form.isComplete)
            #expect(form.submission == original && form.authority === authority)
            let saved = try await f.local.loadConfirmed()
            #expect(saved.planningRecords.count == 1 && saved.activityByGroup[f.group]?.count == 1)
            let duplicate = await form.save()
            #expect(duplicate == nil)
        }
    }

    @Test func heldAdmissionRejectsDoubleTapAndProfileRoundTrip() async throws {
        try await withMovieNightEditFixture { f in
            let form = try f.schedulingForm()
            let gate = SnapshotBuildTestGate()
            f.control.accessGate = gate
            let task = Task { await form.save() }
            try await dataSafetyEventually("Festlegung wartet an der injizierten Schreibzulassung.") { gate.isHolding }
            let original = try #require(form.submission)
            let duplicate = await form.save()
            #expect(duplicate == nil && form.submission == original)
            f.users.selectedUser = f.namesake
            f.users.selectedUser = f.member
            gate.release()
            let result = await task.value
            #expect(result == nil && !form.isCurrent && !form.canSave && !form.isComplete)
            let saved = try await f.local.loadConfirmed()
            #expect(saved.planningRecords.isEmpty && saved.eventsByGroup[f.group]?.first == f.event)
        }
    }

    @Test func deniedCloudAdmissionNeverUsesTheLocalProposerAsFallbackPermission() async throws {
        try await withMovieNightEditFixture { f in
            let form = try f.schedulingForm()
            f.control.accessError = MovieNightPlanningError.permissionDenied
            let result = await form.save()
            #expect(result == .permissionDenied && !form.isComplete && !form.canSave)
            let saved = try await f.local.loadConfirmed()
            #expect(saved.planningRecords.isEmpty)
        }
    }

    @Test func aForeignEventChangeRequiresClosingAndOpeningANewConfirmation() async throws {
        try await withMovieNightEditFixture { f in
            let form = try f.schedulingForm()
            let change = MovieNightEventChange(baseline: f.event, note: .set("Ein anderer Stand"))
            _ = await f.nights.apply(change, authority: f.planningAuthority())
            #expect(!form.canSave && form.baseline == f.event)
            let result = await form.save()
            #expect(result == nil && form.submission == nil)
            let saved = try await f.local.loadConfirmed()
            #expect(saved.planningRecords.count == 1)
        }
    }
}

@MainActor
extension CompletionWorkflowFixture {
    func schedulingForm(release: Bool = false) throws -> MovieNightSchedulingFormModel {
        try MovieNightSchedulingFormModel(event: currentPlanningEvent(), releasesScheduling: release,
            movies: movies, users: users, nights: nights, completion: coordinator,
            authority: planningAuthority(), now: { self.control.instant })
    }
}
