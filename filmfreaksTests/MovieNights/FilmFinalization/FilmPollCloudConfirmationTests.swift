import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct FilmPollCloudConfirmationTests {
    @Test func cloudStagingCannotInventAnAssignedFilmOrAnEventCommitProof() async throws {
        try await withPlanningFixture { f in
            let poll = try await FilmPollTestSupport.seed(f)
            let plan = try FilmFinalizationTestSupport.plan(poll, fixture: f, optionIndex: 1)
            _ = try await FilmFinalizationTestSupport.intent(plan, fixture: f)
            _ = try await FilmFinalizationTestSupport.claim(plan, fixture: f)
            let before = try await f.local.loadConfirmed()
            let staged = try await f.local.commitFinalizationEvent(plan, cloudPending: true,
                permit: MovieNightCompletionPermit())
            #expect(staged.record.phase == .claimed)
            #expect(staged.record.cloudPending)
            #expect(staged.snapshot.eventsByGroup == before.eventsByGroup)
            #expect(staged.snapshot.activityByGroup == before.activityByGroup)
            let restarted = MovieNightLocalPersistence(baseDirectory:
                f.resources.rootURL.appendingPathComponent("nights"))
            let recovered = try await restarted.loadConfirmed()
            #expect(recovered.pollFinalizations.first?.phase == .claimed)
            #expect(recovered.pollFinalizations.first?.plan == plan)
            #expect(recovered.eventsByGroup[f.group] == [f.event])
            await #expect(throws: MovieNightPollError.conflict) {
                _ = try await restarted.confirmFilmFinalizationTarget(plan, event: f.event,
                    permit: MovieNightCompletionPermit())
            }
            let resolved = try plan.resolvedPoll(deliveryAttemptID: nil)
            await #expect(throws: MovieNightPollError.conflict) {
                _ = try await restarted.finishFinalization(plan, poll: resolved,
                    permit: MovieNightCompletionPermit())
            }
            let actualCommitted = try plan.patchedTarget(f.event)
            let confirmed = try await restarted.confirmFilmFinalizationTarget(plan, event: actualCommitted,
                permit: MovieNightCompletionPermit())
            #expect(confirmed.record.phase == .eventCommitted)
            #expect(confirmed.snapshot.eventsByGroup[f.group] == [actualCommitted])
            #expect(confirmed.snapshot.activityByGroup[f.group]?.filter { $0.id == plan.operationID }.count == 1)
            let finished = try await restarted.finishFinalization(plan, poll: resolved,
                permit: MovieNightCompletionPermit())
            #expect(finished.record.phase == .resolved)
        }
    }

    @Test func delayedCloudProofImportPreservesANewerUntouchedLocalNote() async throws {
        try await withPlanningFixture { f in
            let poll = try await FilmPollTestSupport.seed(f)
            let plan = try FilmFinalizationTestSupport.plan(poll, fixture: f, optionIndex: 1)
            _ = try await FilmFinalizationTestSupport.intent(plan, fixture: f)
            _ = try await FilmFinalizationTestSupport.claim(plan, fixture: f)
            _ = try await f.local.commitFinalizationEvent(plan, cloudPending: true,
                permit: MovieNightCompletionPermit())
            let actualRead = try plan.patchedTarget(f.event)
            let noteEdit = MovieNightEventChange(baseline: f.event,
                note: .set("Neuere bereits bestätigte Notiz"),
                requestedAt: PollTestSupport.now.addingTimeInterval(1))
            let newerLocal = try noteEdit.apply(to: f.event, actorID: f.member.id)
            var refreshed = try await f.local.loadConfirmed()
            refreshed.eventsByGroup[f.group] = [newerLocal]
            try await f.local.writeVerified(refreshed)
            let imported = try await f.local.confirmFilmFinalizationTarget(plan, event: actualRead,
                permit: MovieNightCompletionPermit())
            let event = try #require(imported.snapshot.eventsByGroup[f.group]?.first)
            #expect(event.note == newerLocal.note)
            #expect(event.suggestedMovie == plan.filmDecision?.selectedMovie)
            let proof = try plan.hasAppliedProof(event)
            #expect(proof)
        }
    }

    @Test func delayedCloudProofCannotResetAMoreRecentTermOrFilmChange() async throws {
        for changeFilm in [false, true] {
            try await withPlanningFixture { f in
                let poll = try await FilmPollTestSupport.seed(f)
                let plan = try FilmFinalizationTestSupport.plan(poll, fixture: f, optionIndex: 1)
                _ = try await FilmFinalizationTestSupport.intent(plan, fixture: f)
                _ = try await FilmFinalizationTestSupport.claim(plan, fixture: f)
                _ = try await f.local.commitFinalizationEvent(plan, cloudPending: true,
                    permit: MovieNightCompletionPermit())
                let actualRead = try plan.patchedTarget(f.event)
                let change: MovieNightEventChange
                if changeFilm {
                    change = MovieNightEventChange(baseline: f.event,
                        suggestedMovie: .remove, requestedAt: PollTestSupport.now.addingTimeInterval(1))
                } else {
                    change = MovieNightEventChange(baseline: f.event,
                        proposedStart: f.event.proposedStart.addingTimeInterval(60),
                        requestedAt: PollTestSupport.now.addingTimeInterval(1))
                }
                let newerLocal = try change.apply(to: f.event, actorID: f.member.id)
                var refreshed = try await f.local.loadConfirmed()
                refreshed.eventsByGroup[f.group] = [newerLocal]
                try await f.local.writeVerified(refreshed)
                await #expect(throws: (any Error).self) {
                    _ = try await f.local.confirmFilmFinalizationTarget(plan, event: actualRead,
                        permit: MovieNightCompletionPermit())
                }
                let saved = try await f.local.loadConfirmed()
                #expect(saved.eventsByGroup[f.group] == [newerLocal])
                #expect(saved.pollFinalizations.first?.plan == plan)
                #expect(saved.pollFinalizations.first?.phase == .claimed)
            }
        }
    }
}
