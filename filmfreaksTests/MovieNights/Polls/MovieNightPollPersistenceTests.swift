import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightPollPersistenceTests {
    @Test func reservedResultIdentityCannotAliasAnotherPollOrExistingEventInOriginalGroup() async throws {
        let resources = DataSafetyResources(component: "poll-reserved-event-identity")
        defer { try? resources.dispose() }
        let local = MovieNightLocalPersistence(baseDirectory: resources.rootURL)
        let actor = UUID()
        let first = try PollSyncTestSupport.poll(group: "club", actor: actor)
        _ = try await PollPersistenceTestSupport.commit(PollSyncTestSupport.record(first), to: local)
        let secondSource = try PollSyncTestSupport.poll(group: "club", actor: actor)
        let second = PollPersistenceTestSupport.reserving(first.resultEventID, in: secondSource)
        await #expect(throws: MovieNightPollError.conflict) {
            _ = try await PollPersistenceTestSupport.commit(PollSyncTestSupport.record(second), to: local)
        }
        let otherSource = try PollSyncTestSupport.poll(group: "other", actor: actor)
        let other = PollPersistenceTestSupport.reserving(first.resultEventID, in: otherSource)
        _ = try await PollPersistenceTestSupport.commit(PollSyncTestSupport.record(other), to: local)
        let event = CompletionTestData.event()
        var snapshot = try await local.loadConfirmed()
        snapshot.eventsByGroup[event.groupId] = [event]
        try await local.commitSnapshot(snapshot)
        let collisionSource = try PollSyncTestSupport.poll(group: event.groupId, actor: actor)
        let collision = PollPersistenceTestSupport.reserving(event.id, in: collisionSource)
        await #expect(throws: MovieNightPollError.conflict) {
            _ = try await PollPersistenceTestSupport.commit(PollSyncTestSupport.record(collision), to: local)
        }
        let saved = try await local.loadConfirmed()
        #expect(saved.pollRecords.count == 2)
        #expect(saved.eventsByGroup[event.groupId] == [event])
    }

    @Test func independentMembersReplaceOnlyOwnWholeBallotAndWithdrawalSurvivesRestart() async throws {
        let resources = DataSafetyResources(component: "poll-local-members")
        defer { try? resources.dispose() }
        let local = MovieNightLocalPersistence(baseDirectory: resources.rootURL)
        let actor = UUID(), second = UUID()
        let poll = try PollSyncTestSupport.poll(group: "club", actor: actor)
        _ = try await PollPersistenceTestSupport.commit(PollSyncTestSupport.record(poll), to: local)
        let content = try poll.dateContent()
        let option = try #require(content.options.first)
        let first = try PollSyncTestSupport.ballot(poll: poll, member: actor, answers: [.init(optionID: option.id, decision: .yes)])
        let other = try PollSyncTestSupport.ballot(poll: poll, member: second, answers: [.init(optionID: option.id, decision: .maybe)])
        _ = try await PollPersistenceTestSupport.commit(first, to: local)
        _ = try await PollPersistenceTestSupport.commit(other, to: local)
        let withdraw = try PollSyncTestSupport.ballot(poll: poll, member: actor, previous: first.ballot, answers: [])
        _ = try await PollPersistenceTestSupport.commit(withdraw, to: local)
        let restarted = MovieNightLocalPersistence(baseDirectory: resources.rootURL)
        let saved = try await restarted.loadConfirmed()
        let ownValue = PollPersistenceTestSupport.ballot(saved.pollBallotsByGroup["club"] ?? [], memberID: actor)
        let peerValue = PollPersistenceTestSupport.ballot(saved.pollBallotsByGroup["club"] ?? [], memberID: second)
        let own = try #require(ownValue)
        let peer = try #require(peerValue)
        #expect(try own.dateContent(for: poll).answers.isEmpty)
        #expect(peer == other.ballot)
        #expect(saved.pollRecords.count == 4)
        #expect(saved.eventsByGroup.isEmpty)
        await #expect(throws: MovieNightPollError.conflict) {
            _ = try await PollPersistenceTestSupport.commit(first, to: restarted,
                permit: MovieNightCompletionPermit())
            let stale = try PollSyncTestSupport.ballot(poll: poll, member: actor, answers: [.init(optionID: option.id, decision: .no)])
            _ = try await PollPersistenceTestSupport.commit(stale, to: restarted)
        }
        let after = try await restarted.loadConfirmed()
        let afterOwn = PollPersistenceTestSupport.ballot(after.pollBallotsByGroup["club"] ?? [], memberID: actor)
        #expect(afterOwn == own)
    }

    @Test func sameProfileDevicesRequireExactOwnBaselineAndDuplicateDeliveryIsIdempotent() async throws {
        let resources = DataSafetyResources(component: "poll-local-devices")
        defer { try? resources.dispose() }
        let local = MovieNightLocalPersistence(baseDirectory: resources.rootURL)
        let actor = UUID()
        let poll = try PollSyncTestSupport.poll(group: "club", actor: actor)
        let creation = PollSyncTestSupport.record(poll)
        _ = try await PollPersistenceTestSupport.commit(creation, to: local)
        _ = try await PollPersistenceTestSupport.commit(creation, to: local)
        let content = try poll.dateContent()
        let option = try #require(content.options.first)
        let first = try PollSyncTestSupport.ballot(poll: poll, member: actor, answers: [.init(optionID: option.id, decision: .yes)])
        let second = try PollSyncTestSupport.ballot(poll: poll, member: actor, answers: [.init(optionID: option.id, decision: .no)])
        _ = try await PollPersistenceTestSupport.commit(first, to: local)
        await #expect(throws: MovieNightPollError.conflict) {
            _ = try await PollPersistenceTestSupport.commit(second, to: local)
        }
        let saved = try await local.loadConfirmed()
        let expectedBallot = try #require(first.ballot)
        #expect(saved.pollRecords.count == 2)
        #expect(saved.pollBallotsByGroup["club"] == [expectedBallot])
    }

    @Test func oldSnapshotsAndGroupScopedOldAckCannotEraseNewBallotOrOtherGroup() async throws {
        let resources = DataSafetyResources(component: "poll-local-ack")
        defer { try? resources.dispose() }
        let local = MovieNightLocalPersistence(baseDirectory: resources.rootURL)
        let actor = UUID(), sharedID = UUID(), operation = UUID()
        let first = try PollSyncTestSupport.poll(group: "A", actor: actor, id: sharedID, operationID: operation)
        let second = try PollSyncTestSupport.poll(group: "B", actor: actor, id: sharedID, operationID: operation)
        let before = try await local.loadConfirmed()
        _ = try await PollPersistenceTestSupport.commit(PollSyncTestSupport.record(first), to: local)
        _ = try await PollPersistenceTestSupport.commit(PollSyncTestSupport.record(second), to: local)
        try await local.acknowledgePolls(groupID: "A", operationIDs: [operation])
        try await local.commitSnapshot(before)
        let saved = try await local.loadConfirmed()
        #expect(saved.pollsByGroup["A"] == [first])
        #expect(saved.pollsByGroup["B"] == [second])
        let receiptA = PollPersistenceTestSupport.record(saved.pollRecords, groupID: "A")
        let receiptB = PollPersistenceTestSupport.record(saved.pollRecords, groupID: "B")
        #expect(receiptA?.cloudPending == false)
        #expect(receiptB?.cloudPending == true)
    }
}
