import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightCompletionFormRecoveryTests {
    @Test(arguments: [MovieNightCompletionOutcome.Boundary.intent, .movie, .movieProgress, .event])
    func acceptedPartialWorkReopensAndRetriesTheSameOperation(boundary: MovieNightCompletionOutcome.Boundary) async throws {
        let f = try CompletionWorkflowFixture()
        try await f.seed()
        let form = try MovieNightCompletionFormModel(event: f.event, coordinator: f.coordinator)
        form.edit { $0.location = "Eingabe bleibt" }
        let original = form.draft
        let operation = form.operationID
        f.control.stopAfter = boundary
        await form.confirm()
        #expect(form.result?.status == .recoverableFailure)
        #expect(form.accepted && !form.canEdit)
        #expect(form.draft == original && form.operationID == operation)
        form.edit { $0.choice = .withoutMovie; $0.location = "Nicht zulässig" }
        #expect(form.draft == original)
        let current = try #require(f.nights.events(for: f.group).first)
        let reopened = try MovieNightCompletionFormModel(event: current, coordinator: f.coordinator)
        #expect(reopened.operationID == operation && reopened.draft == original)
        #expect(reopened.accepted && !reopened.canEdit)
        #expect(!reopened.hasChanges && reopened.protectsDismissal)
        reopened.requestDiscardConfirmation()
        #expect(reopened.showsDiscardConfirmation)
        reopened.showsDiscardConfirmation = false
        await reopened.confirm()
        #expect(reopened.result?.isLocallyComplete == true)
        #expect(reopened.result?.operationID == operation)
        #expect(try f.journal.entries().count == 1)
        #expect(f.movies.movies.filter { $0.id == f.backlog.id }.count == 1)
        #expect(f.nights.events(for: f.group).first?.completion?.completionID == operation)
        await f.cleanup()
    }

    @Test func permissionFailureBeforeAcceptanceKeepsAllInputsAndAllowsCorrection() async throws {
        let f = try CompletionWorkflowFixture()
        try await f.seed()
        let form = try MovieNightCompletionFormModel(event: f.event, coordinator: f.coordinator)
        form.edit { $0.location = "Bleibt im Formular" }
        f.control.accessError = GroupDiscoveryFailure(kind: .permissionDenied, message: "Nur lesen")
        await form.confirm()
        #expect(form.result?.status == .invalidAction)
        #expect(form.draft.location == "Bleibt im Formular")
        #expect(!form.accepted && form.canEdit)
        #expect(try f.journal.entries().isEmpty)
        #expect(f.movies.backlogMovies == [f.backlog])
        f.control.accessError = nil
        await form.confirm()
        #expect(form.result?.isLocallyComplete == true)
        await f.cleanup()
    }

    @Test func pendingCloudDeliveryIsALocalSuccessAndNeverCreatesAnAutomaticRating() async throws {
        let f = try CompletionWorkflowFixture(cloudQueues: true)
        try await f.seed()
        let form = try MovieNightCompletionFormModel(event: f.event, coordinator: f.coordinator)
        await form.confirm()
        #expect(form.result?.status == .syncPending)
        #expect(form.message?.contains("Synchronisierung ausstehend") == true)
        #expect(try f.movies.ratingJournal.entries(groupId: f.group).isEmpty)
        #expect(f.movieTransport.batches.isEmpty)
        #expect(f.movies.movies.first(where: { $0.id == f.backlog.id })?.ratings == f.backlog.ratings)
        await f.cleanup()
    }
}
