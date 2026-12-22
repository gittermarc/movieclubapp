import Foundation
import Testing
@testable import filmfreaks

extension MovieNightPollBallotSurfaceTests {
    @Test func bulkChangesOnlyOpenFutureDatesAndUndoRestoresTheExactDraft() async throws {
        try await withPlanningFixture { f in
            let poll = try await seed(f, minutes: [30_000_060, 30_000_120, 30_000_180,
                                                  30_000_240, 30_000_300, 30_000_360])
            let options = try poll.dateContent().options
            let model = MovieNightPollBallotModel(poll: poll, authority: f.planningAuthority(),
                makeAuthority: { f.planningAuthority() }, nights: f.nights, users: f.users,
                now: { options[1].startDate })
            model.set(.no, for: options[2].id)
            _ = await model.save()
            model.set(.maybe, for: options[3].id)
            let before = try await f.local.loadConfirmed()
            let draft = model.answers
            #expect(model.futureProgress.total == 4 && model.futureProgress.answered == 2)
            #expect(model.canAcceptOpenDates && !model.canUndoOpenDates)
            let accepted = model.acceptOpenDates()
            #expect(accepted && !model.canAcceptOpenDates && model.canUndoOpenDates)
            #expect(model.answers[options[0].id] == nil && model.answers[options[1].id] == nil)
            #expect(model.answers[options[2].id] == .no && model.answers[options[3].id] == .maybe)
            #expect(model.answers[options[4].id] == .yes && model.answers[options[5].id] == .yes)
            #expect(model.futureProgress.answered == 4 && model.isProtected)
            #expect(model.savedComparison?.counts[options[2].id]?.no == 1)
            #expect(model.savedComparison?.counts[options[3].id]?.maybe == 0)
            #expect(model.savedComparison?.counts[options[4].id]?.yes == 0)
            let same = model.set(.yes, for: options[4].id)
            let unknown = model.set(.no, for: UUID())
            #expect(!same && !unknown && model.canUndoOpenDates)
            let undone = model.undoOpenDates()
            let repeated = model.undoOpenDates()
            #expect(undone && !repeated && model.answers == draft)
            model.acceptOpenDates()
            let reset = model.set(nil, for: options[4].id)
            let staleUndo = model.undoOpenDates()
            #expect(reset && !staleUndo && !model.canAcceptOpenDates)
            #expect(model.answers[options[4].id] == nil && model.answers[options[5].id] == .yes)
            let after = try await f.local.loadConfirmed()
            #expect(after == before)
        }
    }

    @Test func bulkResamplesTheClockBetweenRepeatedBerlinMinutesAndDoesNotAlterDomainRights() async throws {
        try await withPlanningFixture { f in
            let poll = try await seed(f, minutes: [30_415_710, 30_415_770])
            let options = try poll.dateContent().options
            let clock = AcceptanceJourneyClock()
            clock.now = options[0].startDate.addingTimeInterval(-1)
            let model = MovieNightPollBallotModel(poll: poll, authority: f.planningAuthority(),
                makeAuthority: { f.planningAuthority() }, nights: f.nights, users: f.users,
                now: { clock.now })
            #expect(model.canAcceptOpenDates && model.futureProgress.total == 2)
            clock.now = options[0].startDate
            let lateTap = model.acceptOpenDates()
            #expect(!lateTap && model.answers.isEmpty && model.futureProgress.total == 1)
            model.set(.maybe, for: options[0].id)
            #expect(model.futureProgress.answered == 0 && model.canSave)
            clock.now = options[1].startDate
            #expect(model.futureProgress.total == 0 && model.futureProgress.answered == 0)
            _ = await model.save()
            let saved = try #require(model.savedComparison)
            #expect(saved.counts[options[0].id]?.maybe == 1 && saved.counts[options[1].id]?.maybe == 0)
            #expect(!model.hasChanges && !model.canAcceptOpenDates)
        }
    }

    @Test func saveEvenWhenReadBackFailsAndDiscardBothRetireTheLastUndo() async throws {
        try await withPlanningFixture { f in
            let poll = try await seed(f)
            let options = try poll.dateContent().options
            let model = session(poll, f)
            model.acceptOpenDates()
            let draft = model.answers
            f.files.failWrite("movieNights.json", readBack: true)
            _ = await model.save()
            let command = try #require(model.submission)
            let staleUndo = model.undoOpenDates()
            #expect(model.needsStorageRetry && !staleUndo && model.answers == draft)
            #expect(model.savedComparison?.counts[options[0].id]?.yes == 0)
            let accepted = await model.save()
            #expect(accepted == .confirmed(command.id) && !model.canUndoOpenDates && !model.hasChanges)
            #expect(model.savedComparison?.counts[options[0].id]?.yes == 1)
            for option in options { model.set(nil, for: option.id) }
            #expect(model.canSave && model.canAcceptOpenDates)
            model.acceptOpenDates()
            #expect(model.canUndoOpenDates && !model.hasChanges)
            model.discardLocalChanges()
            let afterDiscard = model.undoOpenDates()
            #expect(!afterDiscard && model.answers == draft && !model.isProtected)
            let file = try await f.local.loadConfirmed()
            #expect(file.pollRecords.filter { $0.id == command.id }.count == 1)
        }
    }

    @Test func newVotesUpdateOnlySavedCountsAndAnOwnConflictRequiresReview() async throws {
        try await withPlanningFixture { f in
            let poll = try await seed(f)
            let model = session(poll, f)
            let options = try poll.dateContent().options
            let first = options[0].id
            model.acceptOpenDates()
            let draft = model.answers
            let other = try PollTestSupport.ballot(poll: poll, memberID: f.namesake.id, decision: .no)
            f.nights.pollBallotsByGroup[f.group] = [other]
            let comparison = try #require(model.savedComparison)
            #expect(comparison.counts[first]?.no == 1 && comparison.counts[first]?.yes == 0)
            #expect(comparison.chronologicalOptions == options)
            #expect(model.answers == draft && !model.requiresReview && model.canUndoOpenDates)
            let own = try PollTestSupport.ballot(poll: poll, memberID: f.member.id, decision: .maybe)
            f.nights.pollBallotsByGroup[f.group] = [other, own]
            #expect(model.requiresReview && model.canReviewLatest && !model.canSave)
            #expect(model.savedComparison?.counts[first]?.ownDecision == .maybe)
            let stale = model.undoOpenDates()
            #expect(!stale && model.answers == draft && model.ballotBaseline == nil)
            model.reviewLatest()
            #expect(model.ballotBaseline == own && model.canSave && !model.canUndoOpenDates)
            #expect(model.answers == draft && model.savedComparison?.counts[first]?.no == 1)
            let conflicting = try PollTestSupport.ballot(poll: poll, memberID: f.member.id, decision: .no)
            f.nights.pollBallotsByGroup[f.group] = [own, conflicting, other]
            #expect(model.savedComparison?.ignored.contains(f.member.id) == true)
            #expect(!model.canEdit && !model.canReviewLatest && !model.canSave)
            model.reviewLatest()
            #expect(model.answers == draft && model.ballotBaseline == own && model.isProtected)
            f.nights.pollsByGroup[f.group] = []
            #expect(model.savedComparison == nil && !model.canEdit && model.answers == draft)
        }
    }

    @Test func profileRoundTripAndCancelledAdmissionCannotReuseAnOlderBulkAction() async throws {
        try await withPlanningFixture { f in
            let poll = try await seed(f)
            let stale = session(poll, f)
            stale.acceptOpenDates()
            let draft = stale.answers
            f.users.selectedUser = f.namesake
            f.users.selectedUser = f.member
            let undone = stale.undoOpenDates()
            #expect(!undone && !stale.isCurrent && stale.answers == draft && !stale.canSave)

            let fresh = session(poll, f)
            fresh.acceptOpenDates()
            let gate = SnapshotBuildTestGate()
            f.control.accessGate = gate
            let write = Task { await fresh.save() }
            try await dataSafetyEventually("Die Antwort wartet auf den Schreibzugang.") { gate.isHolding }
            let duringSave = fresh.undoOpenDates()
            #expect(!duringSave && fresh.isSaving)
            write.cancel()
            gate.release()
            _ = await write.value
            f.control.accessGate = nil
            let first = try #require(draft.keys.first)
            let edited = fresh.set(nil, for: first)
            #expect(!edited && fresh.submission == nil && fresh.answers == draft && fresh.isProtected)
            #expect(!fresh.canUndoOpenDates && !fresh.canSave)
            let disk = try await f.local.loadConfirmed()
            #expect(disk.pollBallotsByGroup[f.group]?.isEmpty ?? true)
        }
    }

    @Test func unreadableOrRemovedOwnAnswersAndReplacementDatesCannotTakeOverTheDraft() async throws {
        try await withPlanningFixture { f in
            let poll = try await seed(f)
            let model = session(poll, f)
            model.acceptOpenDates()
            let draft = model.answers
            let key = MovieNightPollIdentity.ballotRecordName(groupID: f.group, pollID: poll.id, memberID: f.member.id)
            f.nights.pollBallotRemovedKeys.insert(key)
            let rejected = model.undoOpenDates()
            #expect(!rejected && !model.canEdit && !model.canSave && model.answers == draft)
            f.nights.pollBallotRemovedKeys.remove(key)
            var unreadable = try PollTestSupport.ballot(poll: poll, memberID: f.member.id)
            unreadable.schemaVersion = 99
            f.nights.pollBallotsByGroup[f.group] = [unreadable]
            model.reviewLatest()
            #expect(model.savedComparison?.ignored.contains(f.member.id) == true)
            #expect(model.requiresReview && !model.canReviewLatest && !model.canEdit && !model.canSave)
            #expect(model.answers == draft && model.ballotBaseline == nil)
            let replacement = try PollTestSupport.poll(groupID: f.group, id: poll.id, creatorID: f.member.id)
            f.nights.pollsByGroup[f.group] = [replacement]
            #expect(model.currentPoll == nil && model.savedComparison == nil)
            #expect(model.isProtected && model.pollBaseline == poll && model.answers == draft)
        }
    }
}
