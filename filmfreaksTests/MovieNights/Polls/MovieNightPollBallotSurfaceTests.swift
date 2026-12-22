import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightPollBallotSurfaceTests {
    @Test func partialAnswersWithdrawalReopeningAndNoopUseTheActualReceiptBoundary() async throws {
        try await withPlanningFixture { f in
            let poll = try await seed(f)
            let model = session(poll, f)
            let options = try poll.dateContent().options
            #expect(!model.canSave && !model.hasChanges)
            #expect(await model.save() == nil)
            let initial = try #require(model.savedComparison?.counts[options[0].id])
            #expect(initial.open == 2 && initial.maybe == 0)
            let changed = model.set(.maybe, for: options[0].id)
            #expect(changed && model.canSave && model.hasChanges)
            #expect(model.futureProgress.answered == 1 && model.futureProgress.total == 2)
            #expect(model.savedComparison?.counts[options[0].id] == initial)
            let accepted = await model.save()
            let first = try #require(model.ballotBaseline)
            #expect(accepted == .confirmed(first.revision))
            #expect(!model.hasChanges && !model.canSave)
            let storedCount = try #require(model.savedComparison?.counts[options[0].id])
            #expect(storedCount.maybe == 1 && storedCount.open == 1 && storedCount.ownDecision == .maybe)
            let same = model.set(.maybe, for: options[0].id)
            #expect(!same && model.outcome == accepted)
            let firstPayload = try first.dateContent(for: poll)
            #expect(firstPayload.answers == [.init(optionID: options[0].id, decision: .maybe)])
            let reopened = session(poll, f)
            #expect(reopened.answers[options[0].id] == .maybe && reopened.answers[options[1].id] == nil)
            #expect(!reopened.canSave)
            let before = try await f.local.loadConfirmed()
            #expect(await reopened.save() == nil)
            let unchanged = try await f.local.loadConfirmed()
            #expect(unchanged == before)
            reopened.set(nil, for: options[0].id)
            #expect(reopened.canSave && reopened.futureProgress.answered == 0)
            #expect(reopened.savedComparison?.counts[options[0].id] == storedCount)
            _ = await reopened.save()
            #expect(reopened.savedComparison?.counts[options[0].id] == initial)
            let withdrawn = try #require(reopened.ballotBaseline)
            let withdrawnPayload = try withdrawn.dateContent(for: poll)
            #expect(withdrawnPayload.answers.isEmpty)
            #expect(withdrawn.revision != first.revision)
            let stored = try await f.local.loadConfirmed()
            #expect(stored.pollBallotsByGroup[f.group]?.count == 1)
            #expect(stored.pollRecords.count == 3)
            #expect(stored.eventsByGroup[f.group] == [f.event])
            #expect(f.movies.movies == [f.watched])
            #expect(f.movies.backlogMovies == [f.backlog])
        }
    }

    @Test func aForeignOwnAnswerNeverReplacesOrUnionsUnsavedInputWithoutReview() async throws {
        try await withPlanningFixture { f in
            let poll = try await seed(f)
            let first = session(poll, f)
            let second = session(poll, f)
            let options = try poll.dateContent().options
            first.set(.yes, for: options[0].id)
            second.set(.no, for: options[1].id)
            _ = await first.save()
            #expect(second.requiresReview)
            #expect(second.answers[options[0].id] == nil && second.answers[options[1].id] == .no)
            #expect(!second.canSave)
            second.reviewLatest()
            #expect(!second.requiresReview && second.canSave)
            #expect(second.answers[options[0].id] == nil && second.answers[options[1].id] == .no)
            _ = await second.save()
            let snapshot = try await f.local.loadConfirmed()
            let saved = try #require(snapshot.pollBallotsByGroup[f.group]?.first)
            let content = try saved.dateContent(for: poll)
            #expect(content.answers == [.init(optionID: options[1].id, decision: .no)])
        }
    }

    @Test func actualReadBackFailureRetainsInputAndRetriesExactlyOneOperation() async throws {
        try await withPlanningFixture { f in
            let poll = try await seed(f)
            let model = session(poll, f)
            let options = try poll.dateContent().options
            model.set(.yes, for: options[0].id)
            f.files.failWrite("movieNights.json", readBack: true)
            let failed = await model.save()
            if let failed, case .storageFailure = failed {} else { Issue.record("Unbestätigtes Read-back muss einen Speicherfehler zeigen.") }
            let original = try #require(model.submission)
            #expect(model.needsStorageRetry && model.canSave && !model.canEdit)
            model.set(.no, for: options[1].id)
            #expect(model.answers[options[1].id] == nil)
            let accepted = await model.save()
            #expect(accepted == .confirmed(original.id))
            #expect(!model.needsStorageRetry && !model.hasChanges)
            let snapshot = try await f.local.loadConfirmed()
            #expect(snapshot.pollRecords.filter { $0.id == original.id }.count == 1)
            #expect(snapshot.pollBallotsByGroup[f.group]?.first?.revision == original.id)
        }
    }

    @Test func doubleTapSharesNoSecondVoteAndContextRoundTripCannotReauthorizeTheSession() async throws {
        try await withPlanningFixture { f in
            let poll = try await seed(f)
            let model = session(poll, f)
            let options = try poll.dateContent().options
            model.set(.yes, for: options[0].id)
            let gate = SnapshotBuildTestGate()
            f.control.accessGate = gate
            let write = Task { await model.save() }
            try await dataSafetyEventually("Antwortsave muss auf die kontrollierte Zulassung warten.") { gate.isHolding }
            #expect(model.isSaving)
            #expect(await model.save() == nil)
            f.activate("different-club")
            f.activate(f.group)
            gate.release()
            _ = await write.value
            #expect(!model.isCurrent && !model.canSave)
            #expect(model.submission == nil && !model.canAcceptOpenDates && !model.canUndoOpenDates)
            #expect(model.answers[options[0].id] == .yes)
            let snapshot = try await f.local.loadConfirmed()
            #expect(snapshot.pollBallotsByGroup[f.group]?.isEmpty ?? true)
            #expect(snapshot.pollRecords.count == 1)
        }
    }

    @Test func cancellationAndUnknownPayloadAreReadableButCannotMutateAnswers() async throws {
        try await withPlanningFixture { f in
            let poll = try await seed(f)
            let model = session(poll, f)
            let options = try poll.dateContent().options
            model.set(.maybe, for: options[0].id)
            let cancel = try MovieNightPollCommand.cancel(baseline: poll, now: PollTestSupport.now)
            _ = await f.nights.performPoll(cancel, authority: f.planningAuthority(), now: PollTestSupport.now)
            #expect(model.requiresReview && !model.canSave && !model.canEdit)
            #expect(model.answers[options[0].id] == .maybe)
            var unknown = poll
            unknown.statusPayload = .init(cloudString: "{\"schemaVersion\":99,\"status\":\"resolved\"}")
            f.nights.pollsByGroup[f.group] = [unknown]
            let readOnly = session(unknown, f)
            #expect(!readOnly.canSave && !readOnly.canEdit)
            #expect(readOnly.currentIssue != nil)
            let rejected = readOnly.acceptOpenDates()
            #expect(!rejected && !readOnly.canUndoOpenDates && readOnly.savedComparison == nil)
            #expect(readOnly.currentPoll?.statusPayload == unknown.statusPayload)
        }
    }

    @Test func confirmedPermissionLossKeepsInputAndDisablesFurtherMutations() async throws {
        try await withPlanningFixture { f in
            let poll = try await seed(f)
            let model = session(poll, f)
            let options = try poll.dateContent().options
            model.set(.yes, for: options[0].id)
            f.control.accessError = MovieNightPlanningError.permissionDenied
            let result = await model.save()
            #expect(result == .permissionDenied)
            #expect(model.answers[options[0].id] == .yes)
            #expect(!model.canEdit && !model.canSave)
            f.control.accessError = nil
            #expect(!model.canEdit && !model.canSave)
            let snapshot = try await f.local.loadConfirmed()
            #expect(snapshot.pollRecords.count == 1)
            #expect(snapshot.pollBallotsByGroup[f.group]?.isEmpty ?? true)
        }
    }

    @Test func pendingAnswerIsAlreadySavedAndRemainsVisibleThroughAReportedSyncFailure() async throws {
        try await withPlanningFixture { f in
            let poll = try await seed(f)
            let transport = PollQueueTestTransport()
            let store = MovieNightStore(useCloud: false, persistence: f.local, defaults: f.resources.defaults,
                contextProvider: { f.movies.ratingWriteContext }, cloudWriter: transport,
                dirtyJournal: f.nightJournal, networkIsAvailable: { false })
            await store.initialLoadTask?.value
            store.activate(context: f.movies.ratingWriteContext)
            let model = MovieNightPollBallotModel(poll: poll, authority: f.planningAuthority(nights: store),
                makeAuthority: { f.planningAuthority(nights: store) }, nights: store, users: f.users,
                now: { PollTestSupport.now })
            let options = try poll.dateContent().options
            model.set(.yes, for: options[0].id)
            let result = await model.save()
            let ballot = try #require(model.ballotBaseline)
            #expect(result == .acceptedPendingSync(ballot.revision))
            let pending = MovieNightPollAnswerStatus(model: model)
            #expect(pending.progress == "1 von 2 beantwortet · Lokal gespeichert")
            #expect(model.savedComparison?.counts[options[0].id]?.yes == 1)
            #expect(!model.hasChanges && !model.needsStorageRetry && !model.isProtected)
            store.lastCloudSyncErrorByGroup[f.group] = "Isolierter Serverfehler"
            #expect(store.pollSyncMessage(groupID: f.group, pollID: poll.id,
                memberID: f.member.id)?.contains("Synchronisierung fehlgeschlagen") == true)
            #expect(model.answers[options[0].id] == .yes)
            #expect(!model.canSave)
            let stored = try await f.local.loadConfirmed()
            #expect(stored.pollBallotsByGroup[f.group]?.first == ballot)
            #expect(stored.pollRecords.first(where: { $0.id == ballot.revision })?.cloudPending == true)
            #expect(transport.attempts == 0)
            store.cloudSyncCoordinator?.cancelScheduledFlush()
            store.acknowledgePolls(groupID: f.group, operationIDs: [ballot.revision])
            await store.flushPendingPersistence()
            let confirmed = MovieNightPollAnswerStatus(model: model)
            #expect(confirmed.progress == "1 von 2 beantwortet · Gespeichert")
            #expect(confirmed.feedback == "Gespeichert.")
            #expect(confirmed.sync == "Gespeichert · Synchronisierung bestätigt.")
            #expect(model.ballotBaseline == ballot && !model.canSave)
        }
    }

    func seed(_ f: CompletionWorkflowFixture, minutes: [Int64] = [30_000_060, 30_000_120]) async throws -> MovieNightPoll {
        let command = try MovieNightPollCommand.createDatePoll(groupID: f.group, creatorID: f.member.id,
            title: "Gemeinsame Termine", options: minutes.map { MovieNightPollDateOption(utcMinute: $0) },
            planningTimeZoneID: "Europe/Berlin", now: PollTestSupport.now)
        let result = await f.nights.performPoll(command, authority: f.planningAuthority(), now: PollTestSupport.now)
        #expect(result == .confirmed(command.id))
        return try #require(f.nights.pollsByGroup[f.group]?.first)
    }

    func session(_ poll: MovieNightPoll, _ f: CompletionWorkflowFixture) -> MovieNightPollBallotModel {
        MovieNightPollBallotModel(poll: poll, authority: f.planningAuthority(), makeAuthority: { f.planningAuthority() },
            nights: f.nights, users: f.users, now: { PollTestSupport.now })
    }
}
