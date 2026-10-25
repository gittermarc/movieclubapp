import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightSchedulingStoreTests {
    @Test func typedActionsLeaveResponsesAndTheMovieDomainUntouchedAndPermitLaterDeclines() async throws {
        try await withPlanningFixture { f in
            let firstAnswer = try f.answerChange(.accepted)
            let answerResult = await f.nights.answer(firstAnswer, authority: f.planningAuthority())
            let expectedAnswer: MovieNightPlanningOutcome = .confirmed(firstAnswer.operationID)
            #expect(answerResult == expectedAnswer)
            let responsesBefore = f.nights.responsesByGroup
            let watched = f.movies.movies
            let backlog = f.movies.backlogMovies
            let baseline = try f.currentPlanningEvent()
            let establish = SchedulingTestSupport.command(baseline)
            let result = await f.nights.establish(establish, authority: f.planningAuthority())
            let expectedEstablishment: MovieNightPlanningOutcome = .confirmed(establish.operationID)
            #expect(result == expectedEstablishment)
            #expect(f.nights.responsesByGroup == responsesBefore)
            let established = try f.currentPlanningEvent()
            #expect(established.hasExplicitScheduling)
            let decline = try f.answerChange(.declined)
            let declineResult = await f.nights.answer(decline, authority: f.planningAuthority())
            let expectedDecline: MovieNightPlanningOutcome = .confirmed(decline.operationID)
            #expect(declineResult == expectedDecline)
            let retained = try f.currentPlanningEvent()
            #expect(retained.schedulingPayload == established.schedulingPayload)
            let allResponses = f.nights.responses(for: f.group, eventId: retained.id)
            let status = SchedulingTestSupport.status(retained, responses: allResponses,
                members: Set(f.users.users.map(\.id)))
            #expect(status == .scheduled)
            let releaseStatus = f.nights.automaticStatusAfterRelease(for: retained,
                members: Set(f.users.users.map(\.id)))
            #expect(releaseStatus == .open)
            let release = SchedulingTestSupport.command(retained, action: .release(automaticStatus: releaseStatus))
            let released = await f.nights.release(release, authority: f.planningAuthority())
            let expectedRelease: MovieNightPlanningOutcome = .confirmed(release.operationID)
            #expect(released == expectedRelease)
            let finalEvent = try f.currentPlanningEvent()
            #expect(!finalEvent.hasExplicitScheduling)
            #expect(finalEvent.status == .open)
            #expect(f.movies.movies == watched)
            #expect(f.movies.backlogMovies == backlog)
            let persisted = try await f.local.loadConfirmed()
            #expect(persisted.planningRecords.count == 4)
        }
    }

    @Test func anotherMemberAndMissingCloudAccessCannotEstablishOrRelease() async throws {
        try await withPlanningFixture { f in
            let command = SchedulingTestSupport.command(f.event)
            f.users.selectedUser = f.namesake
            let denied = await f.nights.establish(command, authority: f.planningAuthority())
            #expect(denied == .permissionDenied)
            f.users.selectedUser = f.member
            f.control.accessError = GroupDiscoveryFailure(kind: .permissionDenied, message: "Nur lesen")
            let cloudDenied = await f.nights.establish(command, authority: f.planningAuthority())
            #expect(cloudDenied == .permissionDenied)
            f.control.accessError = nil
            let accepted = await f.nights.establish(command, authority: f.planningAuthority())
            let expected: MovieNightPlanningOutcome = .confirmed(command.operationID)
            #expect(accepted == expected)
            let established = try f.currentPlanningEvent()
            f.users.selectedUser = f.namesake
            let release = SchedulingTestSupport.command(established, action: .release(automaticStatus: .open))
            let releaseDenied = await f.nights.release(release, authority: f.planningAuthority())
            #expect(releaseDenied == .permissionDenied)
            let after = try f.currentPlanningEvent()
            #expect(after.schedulingPayload == established.schedulingPayload)
            let snapshot = try await f.local.loadConfirmed()
            #expect(snapshot.planningRecords.count == 1)
        }
    }

    @Test(arguments: ["group", "profile", "members", "account"])
    func delayedSchedulingNeverRegainsRightsAfterRoundTrips(kind: String) async throws {
        try await withPlanningFixture { f in
            let gate = SnapshotBuildTestGate()
            f.control.accessGate = gate
            let command = SchedulingTestSupport.command(f.event)
            let authority = f.planningAuthority()
            let task = Task { await f.nights.establish(command, authority: authority) }
            try await dataSafetyEventually("Festlegung wartet auf die originale Schreibzulassung.") { gate.isHolding }
            switch kind {
            case "group": f.activate("completion-other"); f.activate(f.group)
            case "profile": f.users.selectedUser = f.namesake; f.users.selectedUser = f.member
            case "members": f.users.users = [f.namesake]; f.users.users = [f.member, f.namesake]
            default: f.control.ticket = GroupDiscoveryTicket(requestID: UUID(), runtimeID: UUID(), contextRevision: UUID())
            }
            gate.release()
            let result = await task.value
            #expect(result == .invalidContext)
            let snapshot = try await f.local.loadConfirmed()
            #expect(snapshot.planningRecords.isEmpty)
            #expect(snapshot.eventsByGroup[f.group] == [f.event])
        }
    }

    @Test func typedSchedulingRejectsCombinedEditsBeforeTheDurablePipeline() async throws {
        try await withPlanningFixture { f in
            let combined = MovieNightEventChange(baseline: f.event, note: .set("Versteckte Änderung"),
                scheduling: .establish)
            let outcome = await f.nights.establish(combined, authority: f.planningAuthority())
            guard case .conflict = outcome else { Issue.record("Festlegung benötigt eine reine ausdrückliche Absicht."); return }
            let snapshot = try await f.local.loadConfirmed()
            #expect(snapshot.planningRecords.isEmpty)
            #expect(snapshot.eventsByGroup[f.group] == [f.event])
        }
    }

    @Test func aResponseArrivingDuringAdmissionRemainsIndependentOfTheAcceptedFact() async throws {
        try await withPlanningFixture { f in
            let gate = SnapshotBuildTestGate()
            f.control.accessGate = gate
            let command = SchedulingTestSupport.command(f.event)
            let authority = f.planningAuthority()
            let task = Task { await f.nights.establish(command, authority: authority) }
            try await dataSafetyEventually("Festlegung wartet vor der dauerhaften Annahme.") { gate.isHolding }
            let response = try PlanningTestSupport.bound(.declined, event: f.event, userID: f.namesake.id)
            f.nights.responsesByGroup[f.group] = [response]
            f.nights.persist()
            await f.nights.flushPendingPersistence()
            gate.release()
            let result = await task.value
            let expected: MovieNightPlanningOutcome = .confirmed(command.operationID)
            #expect(result == expected)
            let event = try f.currentPlanningEvent()
            #expect(event.hasExplicitScheduling)
            let snapshot = try await f.local.loadConfirmed()
            #expect(snapshot.responsesByGroup[f.group] == [response])
            #expect(snapshot.planningRecords.count == 1)
            let effectiveStatus = SchedulingTestSupport.status(event, responses: [response],
                members: Set(f.users.users.map(\.id)))
            #expect(effectiveStatus == .scheduled)
        }
    }
}
