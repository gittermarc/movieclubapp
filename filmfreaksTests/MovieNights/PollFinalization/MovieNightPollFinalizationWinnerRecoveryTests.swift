import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightPollFinalizationWinnerRecoveryTests {
    @Test func importedServerWinnerRetiresOnlyTheUnclaimedLocalLosingChoice() async throws {
        try await withPlanningFixture { f in
            let poll = try await PollFinalizationTestSupport.seed(f)
            let losing = try plan(poll, option: 0, fixture: f)
            let winner = try plan(poll, option: 1, fixture: f)
            _ = try await intent(losing, fixture: f)
            var incoming = try await f.local.loadConfirmed()
            let winnerClaim = try winner.claimedPoll
            incoming.pollsByGroup[f.group] = [winnerClaim]
            try await f.local.commitSnapshot(incoming)
            let accepted = try await intent(winner, fixture: f)
            let retired = accepted.snapshot.pollFinalizations.first { $0.id == losing.operationID }
            let current = accepted.snapshot.pollFinalizations.first { $0.id == winner.operationID }
            #expect(retired?.isRetired == true && retired?.phase == .intent)
            #expect(current?.isRetired == false && current?.plan == winner)
            #expect(accepted.snapshot.pollFinalizations.count == 2)
            await #expect(throws: MovieNightPollError.conflict) { _ = try await intent(losing, fixture: f) }
            _ = try await f.local.acceptFinalizationClaim(winner, poll: winnerClaim,
                permit: MovieNightCompletionPermit())
            _ = try await f.local.commitFinalizationEvent(winner, cloudPending: true,
                permit: MovieNightCompletionPermit())
            let saved = try await f.local.loadConfirmed()
            let targets = saved.eventsByGroup[f.group]?.filter { $0.id == poll.resultEventID }
            #expect(targets == [winner.resultEvent])
            #expect(targets?.first?.proposedStart != losing.resultEvent.proposedStart)
            #expect(saved.responsesByGroup[f.group]?.isEmpty ?? true)
        }
    }

    @Test func exactLateServerClaimCanRecoverRetiredIntentWithoutReauthorizingAnUnclaimedRetry() async throws {
        try await withPlanningFixture { f in
            let poll = try await PollFinalizationTestSupport.seed(f)
            let original = try plan(poll, option: 0, fixture: f)
            _ = try await intent(original, fixture: f)
            _ = try await f.local.retireFinalizationIntent(original, permit: MovieNightCompletionPermit())
            let retiredSnapshot = try await f.local.loadConfirmed()
            await #expect(throws: MovieNightPollError.conflict) { _ = try await intent(original, fixture: f) }
            var authoritative = retiredSnapshot
            let serverClaim = try original.claimedPoll
            authoritative.pollsByGroup[f.group] = [serverClaim]
            try await f.local.commitSnapshot(authoritative)
            let recovered = try await intent(original, fixture: f)
            #expect(recovered.record.phase == .claimed && !recovered.record.isRetired)
            #expect(recovered.record.poll == serverClaim)
            #expect(recovered.snapshot.pollFinalizations.count == 1)
            try await f.local.commitSnapshot(retiredSnapshot)
            let afterStaleRetirement = try await f.local.loadConfirmed()
            #expect(afterStaleRetirement.pollFinalizations.first?.phase == .claimed)
            #expect(afterStaleRetirement.pollFinalizations.first?.isRetired == false)
            let event = try await f.local.commitFinalizationEvent(original, cloudPending: true,
                permit: MovieNightCompletionPermit())
            let targets = event.snapshot.eventsByGroup[f.group]?.filter { $0.id == poll.resultEventID }
            #expect(targets == [original.resultEvent])
            #expect(event.record.id == original.operationID)
        }
    }

    private func plan(_ poll: MovieNightPoll, option index: Int,
                      fixture f: CompletionWorkflowFixture) throws -> MovieNightPollFinalizationPlan {
        let selected = try PollFinalizationTestSupport.option(poll, at: index)
        return try MovieNightPollFinalizationPlan(baseline: poll, selectedOptionID: selected.id,
            actorID: f.member.id, actorName: f.member.name, memberIDs: Set(f.users.users.map(\.id)),
            ballots: [], now: PollFinalizationTestSupport.now)
    }

    private func intent(_ plan: MovieNightPollFinalizationPlan,
                        fixture f: CompletionWorkflowFixture) async throws -> MovieNightLocalPersistence.FinalizationReceipt {
        try await f.local.commitFinalizationIntent(plan, activationID: f.movies.ratingWriteContext.activationID,
            profileActivationID: f.users.groupActivationID, permit: MovieNightCompletionPermit())
    }
}

extension MovieNightPollFinalizationWinnerRecoveryTests {
    @Test func reopeningPendingDeliveryAfterItsStartKeepsTheClaimAndAllAttendanceOpen() async throws {
        try await withPlanningFixture { f in
            let poll = try await PollFinalizationTestSupport.seed(f, note: "Popcorn")
            let winner = try plan(poll, option: 1, fixture: f)
            let cloud = FinalizationQueueTestTransport()
            cloud.source = .init(poll: poll, ballots: [])
            let first = await store(f, cloud: cloud)
            defer { first.cloudSyncCoordinator?.cancelScheduledFlush() }
            let result = await first.finalizePoll(winner, authority: f.planningAuthority(nights: first),
                now: PollTestSupport.now)
            try #require(result == .acceptedPendingSync(winner.operationID))
            await first.flushPendingPersistence()
            let journal = try f.nightJournal.entriesConfirmed(groupId: f.group)
            #expect(journal.count == 1 && journal.first?.finalizationPlan == winner)
            let claimed = try winner.claimedPoll
            let late = try PollTestSupport.ballot(poll: poll, memberID: f.namesake.id, decision: .no)
            cloud.source = .init(poll: claimed, ballots: [late])
            let restarted = await store(f, cloud: cloud)
            defer { restarted.cloudSyncCoordinator?.cancelScheduledFlush() }
            let source = try #require(restarted.pollsByGroup[f.group]?.first { $0.id == poll.id })
            restarted.pollBallotsByGroup[f.group] = [late]
            let model = MovieNightPollFinalizationModel(poll: source,
                authority: f.planningAuthority(nights: restarted), movies: f.movies, nights: restarted,
                users: f.users, makeAuthority: { f.planningAuthority(nights: restarted) },
                now: { winner.resultEvent.proposedStart.addingTimeInterval(30) })
            #expect(model.submission == winner && model.isResuming && !model.canRetire)
            #expect(model.syncMessage?.contains("ausstehend") == true)
            #expect(model.comparison?.evaluation != winner.evaluation)
            let prepared = model.prepareConfirmation()
            try #require(prepared)
            await model.save(confirmedOperationID: winner.operationID)
            #expect(model.outcome == .acceptedPendingSync(winner.operationID))
            let disk = try await f.local.loadConfirmed()
            #expect(disk.pollFinalizations.count == 1 && disk.pollFinalizations.first?.plan == winner)
            let events = disk.eventsByGroup[f.group]?.filter { $0.id == poll.resultEventID }
            #expect(events == [winner.resultEvent] && winner.resultEvent.suggestedMovie == nil)
            #expect(winner.resultEvent.note == poll.title + "\n\nPopcorn")
            let attendance = (disk.responsesByGroup[f.group] ?? []).filter { $0.eventId == poll.resultEventID }
            let counts = MovieNightEffectiveResponses.counts(event: winner.resultEvent,
                responses: attendance, members: Set(winner.memberIDs))
            #expect(attendance.isEmpty && counts.open == 2 && counts.accepted == 0 && counts.declined == 0)
            let after = try f.nightJournal.entriesConfirmed(groupId: f.group)
            #expect(after == journal && cloud.delivered.isEmpty)
            await restarted.flushPendingPersistence()
        }
    }

    private func store(_ f: CompletionWorkflowFixture, cloud: FinalizationQueueTestTransport) async -> MovieNightStore {
        let store = MovieNightStore(useCloud: false, persistence: f.local, defaults: f.resources.defaults,
            contextProvider: { f.movies.ratingWriteContext }, cloudWriter: cloud,
            dirtyJournal: f.nightJournal, networkIsAvailable: { false }, finalizationCloud: cloud)
        await store.initialLoadTask?.value
        store.activate(context: f.movies.ratingWriteContext)
        return store
    }
}

extension MovieNightPollFinalizationWinnerRecoveryTests {
    @Test func anOpenServerReadCannotSwapVotersBehindIdenticalTotalsAndRevisions() async throws {
        try await withPlanningFixture { f in
            let poll = try await PollFinalizationTestSupport.seed(f)
            let option = try PollFinalizationTestSupport.option(poll)
            let third = User(id: UUID(), name: "Drittes Mitglied")
            f.users.users = [f.member, f.namesake, third]
            let members = Set(f.users.users.map(\.id))
            let yes = try PollTestSupport.ballot(poll: poll, memberID: f.namesake.id, decision: .yes)
            let no = try PollTestSupport.ballot(poll: poll, memberID: third.id, decision: .no)
            let original = try MovieNightPollFinalizationPlan(baseline: poll, selectedOptionID: option.id,
                actorID: f.member.id, actorName: f.member.name, memberIDs: members, ballots: [yes, no],
                now: PollFinalizationTestSupport.now)
            var switchedYes = yes
            var switchedNo = no
            switchedYes.payload = no.payload
            switchedNo.payload = yes.payload
            let switched = [switchedYes, switchedNo]
            let remote = try MovieNightDatePollEvaluation.project(poll: poll, ballots: switched,
                currentMemberIDs: members, ownMemberID: f.member.id)
            #expect(remote == original.evaluation && !original.matchesReviewedDateVotes(switched))
            #expect(original.matchesReviewedDateVotes([no, yes, yes]))
            let cloud = FinalizationQueueTestTransport()
            cloud.source = .init(poll: poll, ballots: switched)
            let active = await store(f, cloud: cloud)
            defer { active.cloudSyncCoordinator?.cancelScheduledFlush() }
            active.pollBallotsByGroup[f.group] = [yes, no]
            let result = await active.finalizePoll(original, authority: f.planningAuthority(nights: active),
                now: PollFinalizationTestSupport.now)
            if case .conflict = result {} else { Issue.record("Die gelesenen Namen passen nicht mehr zur Auswahl.") }
            let saved = try await f.local.loadConfirmed()
            #expect(saved.pollFinalizations.first?.phase == .intent && saved.pollFinalizations.first?.plan == original)
            #expect(saved.eventsByGroup[f.group] == [f.event] && cloud.delivered.isEmpty)
            await active.flushPendingPersistence()
        }
    }
}
