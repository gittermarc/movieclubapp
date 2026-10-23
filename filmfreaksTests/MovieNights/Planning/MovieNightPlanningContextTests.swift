import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightPlanningContextTests {
    @Test(arguments: ["group", "profile", "member", "account"])
    func originalRightsDoNotReviveAcrossRoundTrips(kind: String) async throws {
        try await withPlanningFixture { f in
            let gate = SnapshotBuildTestGate()
            f.control.accessGate = gate
            let change = MovieNightEventChange(baseline: f.event, note: .set("Ursprüngliche Absicht"))
            let authority = f.planningAuthority()
            let task = Task { await f.nights.apply(change, authority: authority) }
            try await dataSafetyEventually("Zulassung muss kontrolliert warten.") { gate.isHolding }
            switch kind {
            case "group": f.activate("completion-other"); f.activate(f.group)
            case "profile": f.users.selectedUser = f.namesake; f.users.selectedUser = f.member
            case "member": f.users.users = [f.namesake]; f.users.users = [f.member, f.namesake]
            default: f.control.ticket = GroupDiscoveryTicket(requestID: UUID(), runtimeID: UUID(), contextRevision: UUID())
            }
            gate.release()
            let outcome = await task.value
            #expect(outcome == .invalidContext)
            let snapshot = try await f.local.loadConfirmed()
            #expect(snapshot.planningRecords.isEmpty)
            #expect(snapshot.eventsByGroup[f.group] == [f.event])
        }
    }

    @Test func dateMoveWhileAdmissionWaitsCannotRebindThePreviouslyDisplayedAnswer() async throws {
        try await withPlanningFixture { f in
            let gate = SnapshotBuildTestGate()
            f.control.accessGate = gate
            let change = try f.answerChange(.accepted)
            let task = Task { await f.nights.answer(change, authority: f.planningAuthority()) }
            try await dataSafetyEventually("Antwort muss vor der Annahme auf ihre Zulassung warten.") { gate.isHolding }
            let moved = try MovieNightEventChange(baseline: f.event, proposedStart: f.event.proposedStart.addingTimeInterval(3_600))
                .apply(to: f.event, actorID: f.member.id)
            f.nights.eventsByGroup[f.group] = [moved]
            f.nights.persist()
            gate.release()
            let outcome = await task.value
            guard case .conflict = outcome else { Issue.record("Die alte Anzeige braucht erneute Bestätigung."); return }
            #expect(f.nights.responsesByGroup[f.group]?.isEmpty ?? true)
            await f.nights.flushPendingPersistence()
            let persisted = try await f.local.loadConfirmed()
            #expect(persisted.planningRecords.isEmpty)
        }
    }

    @Test func eventRemovalAndReinsertionWhileWaitingNeverReactivatesTheSourceLease() async throws {
        try await withPlanningFixture { f in
            let gate = SnapshotBuildTestGate()
            f.control.accessGate = gate
            let change = MovieNightEventChange(baseline: f.event, note: .set("Zu spät"))
            let task = Task { await f.nights.apply(change, authority: f.planningAuthority()) }
            try await dataSafetyEventually("Änderung muss vor dem Schreiben warten.") { gate.isHolding }
            f.nights.eventsByGroup[f.group] = []
            f.nights.eventsByGroup[f.group] = [f.event]
            gate.release()
            let outcome = await task.value
            guard case .conflict = outcome else { Issue.record("Ein Quellenrundlauf muss entwerten."); return }
            let persisted = try await f.local.loadConfirmed()
            #expect(persisted.planningRecords.isEmpty)
        }
    }

    @Test func readOnlyOrLostCloudPermissionCannotFallBackToLocalAcceptance() async throws {
        try await withPlanningFixture { f in
            f.control.accessError = GroupDiscoveryFailure(kind: .permissionDenied, message: "Nur lesen")
            let change = MovieNightEventChange(baseline: f.event, note: .set("Gesperrt"))
            let readOnlyResult = await f.nights.apply(change, authority: f.planningAuthority())
            #expect(readOnlyResult == .permissionDenied)
            f.control.allowed = false
            let lostAccessResult = await f.nights.apply(change, authority: f.planningAuthority())
            #expect(lostAccessResult == .invalidContext)
            let persisted = try await f.local.loadConfirmed()
            #expect(persisted.planningRecords.isEmpty)
        }
    }

    @Test func removingAndReinsertingASelectedMovieDoesNotReviveTheOriginalSourceRights() async throws {
        try await withPlanningFixture { f in
            var selected = f.backlog
            selected.id = UUID()
            selected.title = "Andere bewusste Auswahl"
            f.movies.backlogMovies = [f.backlog, selected]
            let gate = SnapshotBuildTestGate()
            f.control.accessGate = gate
            let patch = MovieNightEventChange(baseline: f.event, suggestedMovie: .set(MovieNightMovieRef(movie: selected)))
            let task = Task { await f.nights.apply(patch, authority: f.planningAuthority()) }
            try await dataSafetyEventually("Filmauswahl muss vor Annahme warten.") { gate.isHolding }
            f.movies.backlogMovies = [f.backlog]
            f.movies.backlogMovies = [f.backlog, selected]
            gate.release()
            let result = await task.value
            guard case .conflict = result else { Issue.record("Entfernte Quellen dürfen durch Rückkehr kein altes Recht erhalten."); return }
            let persisted = try await f.local.loadConfirmed()
            #expect(persisted.planningRecords.isEmpty)
            let eventAfterConflict = try f.currentPlanningEvent()
            #expect(eventAfterConflict == f.event)
        }
    }
}
