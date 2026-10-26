import Testing
@testable import filmfreaks

@MainActor
struct MovieNightPollCloseDecisionTests {
    @Test func unchangedFormClosesWithoutAQuestionButCommitCannotBeClosed() async {
        let decision = MovieNightPollCloseDecision()
        decision.update(hasChanges: false, isSaving: false)
        let unchanged = await decision.prepareToClose()
        #expect(unchanged)
        #expect(!decision.isAsking)

        decision.update(hasChanges: false, isSaving: true)
        let duringCommit = await decision.prepareToClose()
        #expect(!duringCommit)
        #expect(!decision.isAsking)
    }

    @Test func changedFormWaitsForAnExplicitDiscardAndDoesNotDuplicateCloseRequests() async throws {
        let decision = MovieNightPollCloseDecision()
        decision.update(hasChanges: true, isSaving: false)
        defer { decision.resolve(discard: false) }
        var completed = false
        let close = Task { @MainActor in
            let result = await decision.prepareToClose()
            completed = true
            return result
        }
        try await dataSafetyEventually("Poll close did not request an explicit discard decision") { decision.isAsking }

        #expect(!completed)
        let duplicate = await decision.prepareToClose()
        #expect(!duplicate)
        #expect(decision.isAsking)
        decision.resolve(discard: true)
        let allowed = await close.value

        #expect(allowed)
        #expect(completed)
        #expect(!decision.isAsking)
    }

    @Test func keepEditingRejectsTheHeldCloseWithoutDiscardingTheDirtyState() async throws {
        let decision = MovieNightPollCloseDecision()
        decision.update(hasChanges: true, isSaving: false)
        defer { decision.resolve(discard: false) }
        let close = Task { @MainActor in await decision.prepareToClose() }
        try await dataSafetyEventually("Poll close did not show its discard question") { decision.isAsking }

        decision.resolve(discard: false)
        let allowed = await close.value
        #expect(!allowed)
        #expect(!decision.isAsking)

        let retry = Task { @MainActor in await decision.prepareToClose() }
        try await dataSafetyEventually("Keeping edits must still protect a later close request") { decision.isAsking }
        decision.resolve(discard: false)
        let retryAllowed = await retry.value
        #expect(!retryAllowed)
    }

    @Test func commitStartingWhileDiscardQuestionIsVisibleStillPreventsClose() async throws {
        let decision = MovieNightPollCloseDecision()
        decision.update(hasChanges: true, isSaving: false)
        defer { decision.resolve(discard: false) }
        let close = Task { @MainActor in await decision.prepareToClose() }
        try await dataSafetyEventually("Poll close question did not become visible") { decision.isAsking }

        decision.update(hasChanges: true, isSaving: true)
        decision.resolve(discard: true)
        let allowed = await close.value

        #expect(!allowed)
        #expect(!decision.isAsking)
    }
}
