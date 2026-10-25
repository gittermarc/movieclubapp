import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightPollStoreTombstoneTests {
    @Test func oneRemovedBallotDoesNotBlockAnotherMemberOrTheCreatorsInformationEdit() async throws {
        try await withPlanningFixture { f in
            let create = try MovieNightPollCommand.createDatePoll(groupID: f.group, creatorID: f.member.id,
                title: "Getrennte Stimmzettel", options: [.init(utcMinute: 30_000_060), .init(utcMinute: 30_000_120)],
                planningTimeZoneID: "Europe/Berlin", now: PollTestSupport.now)
            let created = await f.nights.performPoll(create, authority: f.planningAuthority(), now: PollTestSupport.now)
            #expect(created == .confirmed(create.id))
            let poll = try #require(f.nights.pollsByGroup[f.group]?.first)
            let options = try poll.dateContent().options
            let first = try MovieNightPollCommand.answer(poll: poll, baseline: nil, memberID: f.member.id,
                answers: [.init(optionID: options[0].id, decision: .yes)], now: PollTestSupport.now)
            let firstResult = await f.nights.performPoll(first, authority: f.planningAuthority(), now: PollTestSupport.now)
            #expect(firstResult == .confirmed(first.id))
            f.users.selectedUser = f.namesake
            let second = try MovieNightPollCommand.answer(poll: poll, baseline: nil, memberID: f.namesake.id,
                answers: [.init(optionID: options[1].id, decision: .maybe)], now: PollTestSupport.now)
            let secondResult = await f.nights.performPoll(second, authority: f.planningAuthority(), now: PollTestSupport.now)
            #expect(secondResult == .confirmed(second.id))

            var snapshot = try await f.local.loadConfirmed()
            let removedName = MovieNightPollIdentity.ballotRecordName(groupID: f.group,
                pollID: poll.id, memberID: f.member.id)
            snapshot.pollBallotRemovedKeys.insert(removedName)
            let removedIndex = try #require(snapshot.pollRecords.firstIndex {
                $0.groupID == f.group && $0.id == first.id
            })
            snapshot.pollRecords[removedIndex].sourceRemoved = true
            try await f.local.commitSnapshot(snapshot)
            let afterDelete = try await f.local.loadConfirmed()
            f.nights.adoptPollSnapshot(afterDelete)
            #expect(afterDelete.pollBallotsByGroup[f.group]?.count == 1)
            #expect(afterDelete.pollBallotsByGroup[f.group]?.first?.memberID == f.namesake.id)
            let removedReceipt = try #require(afterDelete.pollRecords.first {
                $0.groupID == f.group && $0.id == first.id
            })
            #expect(removedReceipt.sourceRemoved == true)

            let currentSecond = try #require(f.nights.pollBallotsByGroup[f.group]?.first {
                $0.pollID == poll.id && $0.memberID == f.namesake.id
            })
            let changeSecond = try MovieNightPollCommand.answer(poll: poll, baseline: currentSecond,
                memberID: f.namesake.id, answers: [.init(optionID: options[0].id, decision: .no)],
                now: PollTestSupport.now)
            let allowed = await f.nights.performPoll(changeSecond, authority: f.planningAuthority(), now: PollTestSupport.now)
            #expect(allowed == .confirmed(changeSecond.id))

            f.users.selectedUser = f.member
            let edit = try MovieNightPollCommand.updateInformation(baseline: poll,
                title: "Die Abstimmung bleibt bearbeitbar", note: "Nur ein Stimmzettel wurde entfernt.",
                now: PollTestSupport.now)
            let edited = await f.nights.performPoll(edit, authority: f.planningAuthority(), now: PollTestSupport.now)
            #expect(edited == .confirmed(edit.id))
            let oldRetry = await f.nights.performPoll(first, authority: f.planningAuthority(), now: PollTestSupport.now)
            if case .conflict = oldRetry {} else { Issue.record("Ein alter Stimmbeleg darf den entfernten Stimmzettel nicht wiederherstellen.") }
            let currentPoll = try #require(f.nights.pollsByGroup[f.group]?.first)
            let newAttempt = try MovieNightPollCommand.answer(poll: currentPoll, baseline: nil,
                memberID: f.member.id, answers: [.init(optionID: options[0].id, decision: .maybe)],
                now: PollTestSupport.now)
            let denied = await f.nights.performPoll(newAttempt, authority: f.planningAuthority(), now: PollTestSupport.now)
            if case .conflict = denied {} else { Issue.record("Ein bestätigter Tombstone bleibt für genau diesen Stimmzettel maßgeblich.") }
            let final = try await f.local.loadConfirmed()
            #expect(final.pollsByGroup[f.group]?.first?.title == "Die Abstimmung bleibt bearbeitbar")
            #expect(final.pollBallotsByGroup[f.group]?.count == 1)
            let finalBallot = try #require(final.pollBallotsByGroup[f.group]?.first)
            #expect(finalBallot.memberID == f.namesake.id)
            #expect(finalBallot.revision == changeSecond.id)
            #expect(final.pollRecords.count == 5)
            #expect(final.eventsByGroup[f.group] == [f.event])
        }
    }
}
