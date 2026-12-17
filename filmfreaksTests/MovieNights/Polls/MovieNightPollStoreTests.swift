import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightPollStoreTests {
    @Test func differentMembersKeepIndependentWholeBallotsAtTheRealPersistenceBoundary() async throws {
        try await withPlanningFixture { f in
            let create = try createCommand(f)
            let result = await f.nights.performPoll(create, authority: f.planningAuthority(), now: PollTestSupport.now)
            #expect(result == .confirmed(create.id))
            let poll = try #require(f.nights.pollsByGroup[f.group]?.first)
            let secondUsers = UserStore(useCloud: false, persistence: f.persistence, defaults: f.resources.defaults,
                automaticallyLoadInitialCloudData: false, notificationIdentity: f.notificationIdentity,
                contextProvider: { f.movies.ratingWriteContext })
            secondUsers.activate(context: f.movies.ratingWriteContext)
            secondUsers.selectedUser = f.namesake
            let secondNights = MovieNightStore(useCloud: false, persistence: f.local, defaults: f.resources.defaults,
                contextProvider: { f.movies.ratingWriteContext })
            await secondNights.initialLoadTask?.value
            secondNights.activate(context: f.movies.ratingWriteContext)
            let secondAuthority = MovieNightPlanningAuthority(movies: f.movies, users: secondUsers, nights: secondNights,
                authorization: { _ in f.control.currentAuthorization() }, verify: { _ in try await f.control.verify() })
            let option = try poll.dateContent().options[0]
            let first = try MovieNightPollCommand.answer(poll: poll, baseline: nil, memberID: f.member.id,
                answers: [.init(optionID: option.id, decision: .yes)], now: PollTestSupport.now)
            let second = try MovieNightPollCommand.answer(poll: poll, baseline: nil, memberID: f.namesake.id,
                answers: [.init(optionID: option.id, decision: .maybe)], now: PollTestSupport.now)
            let firstWrite = Task { await f.nights.performPoll(first, authority: f.planningAuthority(), now: PollTestSupport.now) }
            let secondWrite = Task { await secondNights.performPoll(second, authority: secondAuthority, now: PollTestSupport.now) }
            let values = await (firstWrite.value, secondWrite.value)
            #expect(values.0 == .confirmed(first.id))
            #expect(values.1 == .confirmed(second.id))
            let snapshot = try await f.local.loadConfirmed()
            let ballots = snapshot.pollBallotsByGroup[f.group] ?? []
            #expect(ballots.count == 2)
            let evaluation = try MovieNightDatePollEvaluation.project(poll: poll, ballots: ballots,
                currentMemberIDs: [f.member.id, f.namesake.id], ownMemberID: f.member.id)
            #expect(evaluation.options.first?.yes == 1)
            #expect(evaluation.options.first?.maybe == 1)
            #expect(evaluation.options.first?.open == 0)
            #expect(snapshot.eventsByGroup[f.group] == [f.event])
            await secondNights.flushPendingPersistence()
        }
    }

    @Test func sameMemberOnTwoDevicesGetsConflictInsteadOfAnInventedUnion() async throws {
        try await withPlanningFixture { f in
            let create = try createCommand(f)
            _ = await f.nights.performPoll(create, authority: f.planningAuthority(), now: PollTestSupport.now)
            let poll = try #require(f.nights.pollsByGroup[f.group]?.first)
            let secondNights = MovieNightStore(useCloud: false, persistence: f.local, defaults: f.resources.defaults,
                contextProvider: { f.movies.ratingWriteContext })
            await secondNights.initialLoadTask?.value
            secondNights.activate(context: f.movies.ratingWriteContext)
            let authority = MovieNightPlanningAuthority(movies: f.movies, users: f.users, nights: secondNights,
                authorization: { _ in f.control.currentAuthorization() }, verify: { _ in try await f.control.verify() })
            let options = try poll.dateContent().options
            let first = try MovieNightPollCommand.answer(poll: poll, baseline: nil, memberID: f.member.id,
                answers: [.init(optionID: options[0].id, decision: .yes)], now: PollTestSupport.now)
            let stale = try MovieNightPollCommand.answer(poll: poll, baseline: nil, memberID: f.member.id,
                answers: [.init(optionID: options[1].id, decision: .no)], now: PollTestSupport.now)
            let accepted = await f.nights.performPoll(first, authority: f.planningAuthority(), now: PollTestSupport.now)
            #expect(accepted == .confirmed(first.id))
            let conflict = await secondNights.performPoll(stale, authority: authority, now: PollTestSupport.now)
            if case .conflict = conflict {} else { Issue.record("Eine fremde eigene Geräterevision braucht eine bewusste Konfliktprüfung.") }
            let saved = try await f.local.loadConfirmed()
            let ballot = try #require(saved.pollBallotsByGroup[f.group]?.first)
            let answer = try ballot.dateContent(for: poll)
            #expect(answer.answers == [.init(optionID: options[0].id, decision: .yes)])
            #expect(saved.pollBallotsByGroup[f.group]?.count == 1)
            await secondNights.flushPendingPersistence()
        }
    }

    @Test func readBackFailureRequiresTheSameOperationToBeConfirmedWithoutDuplicateCreation() async throws {
        try await withPlanningFixture { f in
            let create = try createCommand(f)
            f.files.failWrite("movieNights.json", readBack: true)
            let failed = await f.nights.performPoll(create, authority: f.planningAuthority(), now: PollTestSupport.now)
            if case .storageFailure = failed {} else { Issue.record("Read-back ist die Erfolgsgrenze.") }
            #expect(f.nights.pollsByGroup[f.group]?.isEmpty ?? true)
            let retry = await f.nights.performPoll(create, authority: f.planningAuthority(), now: PollTestSupport.now)
            #expect(retry == .confirmed(create.id))
            let snapshot = try await f.local.loadConfirmed()
            #expect(snapshot.pollsByGroup[f.group]?.count == 1)
            #expect(snapshot.pollRecords.count == 1)
            #expect(snapshot.eventsByGroup[f.group] == [f.event])
        }
    }

    @Test(arguments: ["group", "profile", "member", "account"])
    func originalPollAuthorityDoesNotReviveAcrossRoundTrips(kind: String) async throws {
        try await withPlanningFixture { f in
            let gate = SnapshotBuildTestGate()
            f.control.accessGate = gate
            let create = try createCommand(f)
            let authority = f.planningAuthority()
            let write = Task { await f.nights.performPoll(create, authority: authority, now: PollTestSupport.now) }
            try await dataSafetyEventually("Umfragezulassung muss vor dem Commit warten.") { gate.isHolding }
            switch kind {
            case "group": f.activate("completion-other"); f.activate(f.group)
            case "profile": f.users.selectedUser = f.namesake; f.users.selectedUser = f.member
            case "member": f.users.users = [f.namesake]; f.users.users = [f.member, f.namesake]
            default: f.control.ticket = GroupDiscoveryTicket(requestID: UUID(), runtimeID: UUID(), contextRevision: UUID())
            }
            gate.release()
            let result = await write.value
            #expect(result == .invalidContext)
            let snapshot = try await f.local.loadConfirmed()
            #expect(snapshot.pollRecords.isEmpty)
            #expect(snapshot.pollsByGroup[f.group]?.isEmpty ?? true)
        }
    }

    @Test func cancellationAndRemoveReinsertRetireAnAlreadyDisplayedBallot() async throws {
        try await withPlanningFixture { f in
            let create = try createCommand(f)
            _ = await f.nights.performPoll(create, authority: f.planningAuthority(), now: PollTestSupport.now)
            let poll = try #require(f.nights.pollsByGroup[f.group]?.first)
            let option = try poll.dateContent().options[0]
            let answer = try MovieNightPollCommand.answer(poll: poll, baseline: nil, memberID: f.member.id,
                answers: [.init(optionID: option.id, decision: .yes)], now: PollTestSupport.now)
            let gate = SnapshotBuildTestGate()
            f.control.accessGate = gate
            let write = Task { await f.nights.performPoll(answer, authority: f.planningAuthority(), now: PollTestSupport.now) }
            try await dataSafetyEventually("Antwort muss vor ihrer Annahme warten.") { gate.isHolding }
            f.nights.pollsByGroup[f.group] = []
            f.nights.pollsByGroup[f.group] = [poll]
            gate.release()
            let result = await write.value
            if case .conflict = result {} else { Issue.record("Entfernen und Wiedereinsetzen darf keine alte Stimmzulassung beleben.") }
            f.control.accessGate = nil
            let cancel = try MovieNightPollCommand.cancel(baseline: poll, now: PollTestSupport.now)
            let cancelled = await f.nights.performPoll(cancel, authority: f.planningAuthority(), now: PollTestSupport.now)
            #expect(cancelled == .confirmed(cancel.id))
            let stale = await f.nights.performPoll(answer, authority: f.planningAuthority(), now: PollTestSupport.now)
            if case .conflict = stale {} else { Issue.record("Eine abgesagte Abstimmung bleibt geschlossen.") }
            let snapshot = try await f.local.loadConfirmed()
            #expect(snapshot.pollBallotsByGroup[f.group]?.isEmpty ?? true)
        }
    }

    private func createCommand(_ f: CompletionWorkflowFixture) throws -> MovieNightPollCommand {
        try MovieNightPollCommand.createDatePoll(groupID: f.group, creatorID: f.member.id,
            title: "Gemeinsamer Abend", options: [.init(utcMinute: 30_000_060), .init(utcMinute: 30_000_120)],
            planningTimeZoneID: "Europe/Berlin", now: PollTestSupport.now)
    }
}
