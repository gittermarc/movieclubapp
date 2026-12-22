import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightPollDecisionRequestTests {
    @Test func keepThenExplicitDiscardPreservesOnlyTheAlreadySavedBallot() async throws {
        try await withPlanningFixture { f in
            let poll = try await PollFinalizationTestSupport.seed(f)
            let option = try PollFinalizationTestSupport.option(poll)
            try await PollFinalizationTestSupport.vote(f, poll: poll, optionID: option.id, decision: .maybe)
            let model = editor(poll, f)
            model.set(.no, for: option.id)
            let before = try await f.local.loadConfirmed()
            let keep = try #require(MovieNightPollDecisionRequest(model))
            #expect(keep.needsDecision)
            let stayed = await keep.resolve(.keep, movies: f.movies)
            let replay = await keep.resolve(.discard, movies: f.movies)
            #expect(stayed == nil && replay == nil && model.isProtected)
            #expect(model.answers[option.id] == .no && model.savedComparison?.counts[option.id]?.maybe == 1)
            let skip = try #require(MovieNightPollDecisionRequest(model))
            let bypass = await skip.resolve(.unchanged, movies: f.movies)
            #expect(bypass == nil && model.isProtected)
            let discard = try #require(MovieNightPollDecisionRequest(model))
            let result = await discard.resolve(.discard, movies: f.movies)
            let destination = try #require(result)
            #expect(model.answers[option.id] == .maybe && !model.isProtected)
            #expect(destination.comparison?.counts[option.id]?.maybe == 1)
            #expect(destination.selectedOptionID == nil && destination.submission == nil)
            let after = try await f.local.loadConfirmed()
            #expect(after == before)
        }
    }

    @Test func saveAndContinueWaitsForTheReceiptAndUsesANewReadAndAuthorityOnce() async throws {
        try await withPlanningFixture { f in
            let poll = try await PollFinalizationTestSupport.seed(f)
            let options = try poll.dateContent().options
            let model = editor(poll, f)
            model.set(.yes, for: options[1].id)
            let request = try #require(MovieNightPollDecisionRequest(model))
            let gate = SnapshotBuildTestGate()
            f.control.accessGate = gate
            defer { gate.release() }
            let write = Task { await request.resolve(.save, movies: f.movies) }
            try await dataSafetyEventually("Der Entwurf wartet auf die Schreibzulassung.") { gate.isHolding }
            let duplicate = await request.resolve(.discard, movies: f.movies)
            #expect(duplicate == nil && model.isProtected && model.isSaving && !model.canEnterDecision)
            #expect(model.savedComparison?.counts[options[1].id]?.yes == 0)
            let before = try await f.local.loadConfirmed()
            #expect(before.pollRecords.count == 1 && before.pollFinalizations.isEmpty)
            gate.release()
            f.control.accessGate = nil
            let finished = await write.value
            let destination = try #require(finished)
            #expect(destination.openingAuthority !== model.authority && destination.isCurrent)
            #expect(!model.isProtected && !model.requiresReview && model.submission == nil)
            #expect(destination.comparison?.evaluation?.options.first?.option.id == options[1].id)
            #expect(destination.comparison?.counts[options[1].id]?.yes == 1)
            #expect(destination.selectedOptionID == nil && !destination.canConfirm)
            let disk = try await f.local.loadConfirmed()
            #expect(disk.pollRecords.count == 2 && disk.pollFinalizations.isEmpty)
            #expect(disk.pollBallotsByGroup[f.group]?.first == model.ballotBaseline)
            #expect(disk.eventsByGroup[f.group] == [f.event])
        }
    }

    @Test func localReceiptOpensComparisonButDoesNotBypassTheCloudRequirement() async throws {
        try await withPlanningFixture { f in
            let poll = try await PollFinalizationTestSupport.seed(f)
            let transport = PollQueueTestTransport()
            let store = MovieNightStore(useCloud: false, persistence: f.local, defaults: f.resources.defaults,
                contextProvider: { f.movies.ratingWriteContext }, cloudWriter: transport,
                dirtyJournal: f.nightJournal, networkIsAvailable: { false })
            await store.initialLoadTask?.value
            store.activate(context: f.movies.ratingWriteContext)
            let model = MovieNightPollBallotModel(poll: poll, authority: f.planningAuthority(nights: store),
                makeAuthority: { f.planningAuthority(nights: store) }, nights: store,
                users: f.users, now: { PollTestSupport.now })
            let id = try PollFinalizationTestSupport.option(poll).id
            model.set(.yes, for: id)
            let request = try #require(MovieNightPollDecisionRequest(model))
            let result = await request.resolve(.save, movies: f.movies)
            let decision = try #require(result)
            let ballot = try #require(model.ballotBaseline)
            #expect(model.outcome == .acceptedPendingSync(ballot.revision))
            #expect(decision.syncMessage?.contains("Synchronisierung ausstehend") == true)
            #expect(decision.comparison?.counts[id]?.yes == 1 && !model.isProtected)
            decision.select(id)
            let prepared = decision.prepareConfirmation()
            #expect(decision.selectedOptionID == id && !decision.canConfirm && !prepared)
            #expect(decision.submission == nil && transport.attempts == 0)
            store.cloudSyncCoordinator?.cancelScheduledFlush()
            await store.flushPendingPersistence()
            let disk = try await f.local.loadConfirmed()
            #expect(disk.pollBallotsByGroup[f.group]?.first == ballot)
            #expect(disk.pollFinalizations.isEmpty && disk.eventsByGroup[f.group] == [f.event])
        }
    }

    @Test func readBackFailureStaysInAnswersAndRetryUsesTheOnlyOriginalOperation() async throws {
        try await withPlanningFixture { f in
            let poll = try await PollFinalizationTestSupport.seed(f)
            let id = try PollFinalizationTestSupport.option(poll).id
            let model = editor(poll, f)
            model.set(.no, for: id)
            let request = try #require(MovieNightPollDecisionRequest(model))
            f.files.failWrite("movieNights.json", readBack: true)
            let failed = await request.resolve(.save, movies: f.movies)
            let original = try #require(model.submission)
            #expect(failed == nil && model.isProtected && model.needsStorageRetry)
            #expect(model.answers[id] == .no && MovieNightPollDecisionRequest(model) == nil)
            let receipt = await model.save()
            #expect(receipt == .confirmed(original.id) && model.ballotBaseline?.revision == original.id)
            let retry = try #require(MovieNightPollDecisionRequest(model))
            #expect(!retry.needsDecision)
            let destination = await retry.resolve(.unchanged, movies: f.movies)
            #expect(destination?.comparison?.counts[id]?.no == 1)
            let disk = try await f.local.loadConfirmed()
            #expect(disk.pollRecords.filter { $0.id == original.id }.count == 1)
            #expect(disk.pollFinalizations.isEmpty && disk.eventsByGroup[f.group] == [f.event])
        }
    }

    @Test func aNewEditOrDeniedFactoryCannotBeDiscardedByAnOldQuestion() async throws {
        try await withPlanningFixture { f in
            let poll = try await PollFinalizationTestSupport.seed(f)
            let id = try PollFinalizationTestSupport.option(poll).id
            let model = editor(poll, f)
            model.set(.maybe, for: id)
            let prompt = try #require(MovieNightPollDecisionRequest(model))
            model.set(.no, for: id)
            let changed = await prompt.resolve(.discard, movies: f.movies)
            #expect(changed == nil && model.answers[id] == .no && model.isProtected)
            let denied = MovieNightPollBallotModel(poll: poll, authority: f.planningAuthority(),
                makeAuthority: { nil }, nights: f.nights, users: f.users, now: { PollTestSupport.now })
            denied.set(.yes, for: id)
            let stale = try #require(MovieNightPollDecisionRequest(denied))
            let closed = await stale.resolve(.discard, movies: f.movies)
            #expect(closed == nil && denied.answers[id] == .yes && denied.isProtected)
            f.users.selectedUser = f.namesake
            let other = editor(poll, f)
            #expect(other.canEdit && MovieNightPollDecisionRequest(other) == nil)
            f.users.selectedUser = f.member
            #expect(!model.canEnterDecision && !denied.canEnterDecision)
        }
    }

    @Test func concurrentOwnVoteRequiresReviewAndDoesNotSilentlyOpenTheDecision() async throws {
        try await withPlanningFixture { f in
            let poll = try await PollFinalizationTestSupport.seed(f)
            let id = try PollFinalizationTestSupport.option(poll).id
            let model = editor(poll, f)
            model.set(.yes, for: id)
            let prompt = try #require(MovieNightPollDecisionRequest(model))
            try await PollFinalizationTestSupport.vote(f, poll: poll, optionID: id, decision: .no)
            let next = await prompt.resolve(.save, movies: f.movies)
            #expect(next == nil && model.requiresReview && !model.canEnterDecision)
            #expect(model.isProtected && model.answers[id] == .yes)
            model.reviewLatest()
            #expect(model.canEnterDecision && model.canSave && model.answers[id] == .yes)
            let saved = try await f.local.loadConfirmed()
            #expect(saved.pollRecords.count == 2 && saved.pollFinalizations.isEmpty)
        }
    }

    @Test func switchingGroupAndBackDuringSaveCannotOpenTheComparison() async throws {
        try await withPlanningFixture { f in
            let poll = try await PollFinalizationTestSupport.seed(f)
            let model = editor(poll, f)
            model.acceptOpenDates()
            let draft = model.answers
            let request = try #require(MovieNightPollDecisionRequest(model))
            let gate = SnapshotBuildTestGate()
            f.control.accessGate = gate
            defer { gate.release() }
            let write = Task { await request.resolve(.save, movies: f.movies) }
            try await dataSafetyEventually("Die Entscheidung wartet auf den Speicherbeleg.") { gate.isHolding }
            f.activate("completion-other")
            f.activate(f.group)
            gate.release()
            f.control.accessGate = nil
            let next = await write.value
            #expect(next == nil && !model.isCurrent && model.isProtected && model.answers == draft)
            let disk = try await f.local.loadConfirmed()
            #expect(disk.pollRecords.count == 1 && disk.pollFinalizations.isEmpty)
        }
    }

    private func editor(_ poll: MovieNightPoll, _ f: CompletionWorkflowFixture) -> MovieNightPollBallotModel {
        MovieNightPollBallotModel(poll: poll, authority: f.planningAuthority(),
            makeAuthority: { f.planningAuthority() }, nights: f.nights, users: f.users, now: { PollTestSupport.now })
    }
}
