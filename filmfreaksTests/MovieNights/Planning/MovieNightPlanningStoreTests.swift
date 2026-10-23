import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightPlanningStoreTests {
    @Test func proposalAndAnswersAreExplicitlyBoundAndMoveOpensEveryMemberWithoutDeletingRecords() async throws {
        try await withPlanningFixture { f in
            let fresh = f.nights.proposeEvent(groupId: f.group,
                proposedStart: f.control.instant.addingTimeInterval(3_600.12345),
                proposerUserId: f.member.id, proposerName: f.member.name)
            #expect(fresh.planningPayload != nil)
            let freshTerm = try fresh.termIdentity()
            #expect(freshTerm.revisionID != nil)
            await f.nights.flushPendingPersistence()
            let answer = try f.answerChange(.accepted)
            let responseResult = await f.nights.answer(answer, authority: f.planningAuthority())
            let expectedResponseResult: MovieNightPlanningOutcome = .confirmed(answer.operationID)
            #expect(responseResult == expectedResponseResult)
            let storedResponse = f.nights.response(for: f.group, eventId: f.event.id, userId: f.member.id)
            let response = try #require(storedResponse)
            #expect(response.answerContextPayload != nil)
            let event = try f.currentPlanningEvent()
            let change = MovieNightEventChange(baseline: event, proposedStart: event.proposedStart.addingTimeInterval(86_400))
            let changeResult = await f.nights.apply(change, authority: f.planningAuthority())
            let expectedChangeResult: MovieNightPlanningOutcome = .confirmed(change.operationID)
            #expect(changeResult == expectedChangeResult)
            let moved = try f.currentPlanningEvent()
            #expect(moved.status == .open)
            let responseAfterMove = f.nights.response(for: f.group, eventId: f.event.id, userId: f.member.id)
            #expect(responseAfterMove == response)
            let movedAnswerProjection = MovieNightEffectiveResponses.project(event: moved, response: response)
            #expect(movedAnswerProjection.validity == .needsAnswer)
            let persisted = try await f.local.loadConfirmed()
            #expect(persisted.planningRecords.count == 2)
            #expect(f.movies.movies == [f.watched])
            #expect(f.movies.backlogMovies == [f.backlog])
        }
    }

    @Test func staleDisplayedAnswerAndEventPatchesReturnConflictAndNoopDoesNoIOWork() async throws {
        try await withPlanningFixture { f in
            let old = try f.currentPlanningEvent()
            let oldAnswer = try f.answerChange(.accepted, displayed: old)
            let move = MovieNightEventChange(baseline: old, proposedStart: old.proposedStart.addingTimeInterval(1_000))
            _ = await f.nights.apply(move, authority: f.planningAuthority())
            let responseResult = await f.nights.answer(oldAnswer, authority: f.planningAuthority())
            guard case .conflict = responseResult else { Issue.record("Veraltete angezeigte Termine benötigen eine neue Bestätigung."); return }
            #expect(f.nights.responsesByGroup[f.group]?.isEmpty ?? true)
            let patchResult = await f.nights.apply(MovieNightEventChange(baseline: old, note: .set("Alt")), authority: f.planningAuthority())
            guard case .conflict = patchResult else { Issue.record("Veraltete Inhaltsbaseline muss Konflikt liefern."); return }
            let current = try f.currentPlanningEvent()
            let url = await f.local.fileURLForTesting()
            let bytes = try Data(contentsOf: url)
            let activity = f.nights.activityByGroup
            let noop = MovieNightEventChange(baseline: current, proposedStart: current.proposedStart)
            let outcome = await f.nights.apply(noop, authority: f.planningAuthority())
            #expect(outcome == .unchanged)
            #expect(f.nights.activityByGroup == activity)
            let bytesAfterNoop = try Data(contentsOf: url)
            #expect(bytesAfterNoop == bytes)
        }
    }

    @Test func actualCurrentMemberMayAnswerButOnlyTheProposerMayChangeContent() async throws {
        try await withPlanningFixture { f in
            f.users.selectedUser = f.namesake
            let edit = MovieNightEventChange(baseline: f.event, note: .set("Nicht mein Vorschlag"))
            let denied = await f.nights.apply(edit, authority: f.planningAuthority())
            #expect(denied == .permissionDenied)
            let ownAnswer = try f.answerChange(.declined)
            let ownAnswerResult = await f.nights.answer(ownAnswer, authority: f.planningAuthority())
            let expectedOwnAnswerResult: MovieNightPlanningOutcome = .confirmed(ownAnswer.operationID)
            #expect(ownAnswerResult == expectedOwnAnswerResult)
            let otherMemberResponse = f.nights.response(for: f.group, eventId: f.event.id, userId: f.member.id)
            #expect(otherMemberResponse == nil)
            f.users.users = [f.member]
            let removed = await f.nights.answer(ownAnswer, authority: f.planningAuthority())
            #expect(removed == .invalidContext)
        }
    }

    @Test func missingEventWrongGroupAndForeignSuggestedMovieHaveNoFallbackWriteRights() async throws {
        try await withPlanningFixture { f in
            var missing = f.event
            missing.id = UUID()
            let result = await f.nights.apply(MovieNightEventChange(baseline: missing, note: .set("Fehlt")), authority: f.planningAuthority())
            guard case .conflict = result else { Issue.record("Ein fehlender Event darf nicht wiederhergestellt werden."); return }
            var foreign = f.event
            foreign.groupId = "andere-gruppe"
            let other = await f.nights.apply(MovieNightEventChange(baseline: foreign, note: .set("Fremd")), authority: f.planningAuthority())
            #expect(other == .invalidContext)
            let fakeMovie = MovieNightMovieRef(movieId: UUID(), title: "Nicht in der Gruppe", year: "2026", posterPath: nil, tmdbId: nil)
            let movieResult = await f.nights.apply(MovieNightEventChange(baseline: f.event, suggestedMovie: .set(fakeMovie)), authority: f.planningAuthority())
            guard case .conflict = movieResult else { Issue.record("Filmreferenzen verleihen keine Quellenrechte."); return }
            let persisted = try await f.local.loadConfirmed()
            #expect(persisted.planningRecords.isEmpty)
        }
    }

    @Test func diskFailureDoesNotPublishSuccessAndRetryUsesTheSameOperation() async throws {
        try await withPlanningFixture { f in
            let change = MovieNightEventChange(baseline: f.event, note: .set("Geprüft"))
            f.files.failWrite("movieNights.json", readBack: true)
            let failed = await f.nights.apply(change, authority: f.planningAuthority())
            guard case .storageFailure = failed else { Issue.record("Read-back ist erforderlich."); return }
            let eventAfterFailure = try f.currentPlanningEvent()
            #expect(eventAfterFailure == f.event)
            let saved = await f.nights.apply(change, authority: f.planningAuthority())
            let expectedSaveResult: MovieNightPlanningOutcome = .confirmed(change.operationID)
            #expect(saved == expectedSaveResult)
            let receipt = try await f.local.loadConfirmed()
            #expect(receipt.planningRecords.count == 1)
            #expect(receipt.activityByGroup[f.group]?.count == 1)
        }
    }
}
