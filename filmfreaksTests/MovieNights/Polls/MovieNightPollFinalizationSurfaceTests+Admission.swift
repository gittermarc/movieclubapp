import Foundation
import Testing
@testable import filmfreaks

extension MovieNightPollFinalizationSurfaceTests {
    @Test func expiryAtConfirmationOrDuringAdmissionCannotCreateAnIntent() async throws {
        for duringAccess in [false, true] {
            try await withPlanningFixture { f in
                let poll = try await seed(f)
                let option = try PollFinalizationTestSupport.option(poll)
                let clock = AcceptanceJourneyClock()
                clock.now = option.startDate.addingTimeInterval(-1)
                let model = model(poll, f, now: { clock.now })
                model.select(option.id)
                let prepared = model.prepareConfirmation()
                try #require(prepared)
                if duringAccess {
                    let gate = SnapshotBuildTestGate()
                    f.control.accessGate = gate
                    let saving = Task { await model.save() }
                    try await dataSafetyEventually("Die vorbereitete Auswahl wartet auf die Schreibprüfung.") { gate.isHolding }
                    clock.now = option.startDate
                    gate.release()
                    await saving.value
                    f.control.accessGate = nil
                } else {
                    clock.now = option.startDate
                    #expect(!model.canConfirm)
                    await model.save()
                }
                #expect(model.submission == nil && model.requiresReview && !model.canConfirm)
                #expect(model.message?.contains("vergangen") == true)
                let after = try await f.local.loadConfirmed()
                #expect(after.pollFinalizations.isEmpty && after.eventsByGroup[f.group] == [f.event])
                let reload: AppRefreshAction = { _, context in AppRefreshResult(context: context, status: .localOnly) }
                await model.refresh(reload)
                #expect(model.selectedOptionID == nil && model.canSelect && !model.canConfirm)
            }
        }
    }

    @Test func aSecondTapAndChangesDuringAccessCannotPublishAStaleResult() async throws {
        for change in ["none", "ballot", "group"] {
            try await withPlanningFixture { f in
                let poll = try await seed(f)
                let option = try PollFinalizationTestSupport.option(poll)
                let model = model(poll, f)
                let ballot = try PollTestSupport.ballot(poll: poll, memberID: f.namesake.id)
                model.select(option.id)
                let prepared = model.prepareConfirmation()
                try #require(prepared)
                let plan = try #require(model.submission)
                let gate = SnapshotBuildTestGate()
                f.control.accessGate = gate
                let saving = Task { await model.save(confirmedOperationID: plan.operationID) }
                try await dataSafetyEventually("Die bestätigte Auswahl hält die Schreibprüfung.") { gate.isHolding }
                #expect(model.isSaving && model.protectsDismissal && !model.canConfirm)
                await model.save(confirmedOperationID: plan.operationID)
                model.cancelConfirmation()
                #expect(model.submission == plan)
                if change == "ballot" {
                    f.nights.pollBallotsByGroup[f.group] = [ballot]
                    f.nights.pollBallotsByGroup[f.group] = []
                } else if change == "group" {
                    f.activate("completion-other")
                    f.activate(f.group)
                }
                gate.release()
                await saving.value
                f.control.accessGate = nil
                let saved = try await f.local.loadConfirmed()
                let targets = saved.eventsByGroup[f.group]?.filter { $0.id == poll.resultEventID } ?? []
                if change == "none" {
                    #expect(model.outcome == .confirmed(plan.operationID) && model.isComplete)
                    #expect(targets == [plan.resultEvent] && saved.pollFinalizations.count == 1)
                    #expect(saved.pollFinalizations.first?.plan == plan)
                    #expect(saved.responsesByGroup[f.group]?.isEmpty ?? true)
                } else {
                    #expect(targets.isEmpty && saved.pollFinalizations.isEmpty && !model.isComplete)
                    if change == "ballot" { #expect(model.requiresReview && model.canRefresh) }
                    else { #expect(!model.isCurrent && model.outcome == nil) }
                }
            }
        }
    }

    @Test func missingFreshAuthorityNeverFallsBackToTheOpeningPermission() async throws {
        try await withPlanningFixture { f in
            let poll = try await seed(f)
            let option = try PollFinalizationTestSupport.option(poll)
            let access = ApprovalSource()
            access.authority = f.planningAuthority()
            let model = MovieNightPollFinalizationModel(poll: poll, authority: f.planningAuthority(),
                movies: f.movies, nights: f.nights, users: f.users, makeAuthority: { access.authority },
                now: { PollTestSupport.now })
            model.select(option.id)
            let prepared = model.prepareConfirmation()
            try #require(prepared)
            access.authority = nil
            await model.save()
            #expect(model.requiresReview && model.submission == nil && model.outcome == nil)
            let after = try await f.local.loadConfirmed()
            #expect(after.pollFinalizations.isEmpty && after.eventsByGroup[f.group] == [f.event])
        }
    }
}

@MainActor
private final class ApprovalSource {
    var authority: MovieNightPlanningAuthority?
}
