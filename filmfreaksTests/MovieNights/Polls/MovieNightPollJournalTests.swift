import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightPollJournalTests {
    @Test func twoMembersAndEqualPollUUIDsInOtherGroupsHaveIndependentDurableRows() throws {
        let resources = DataSafetyResources(component: "poll-journal-identities")
        defer { try? resources.dispose() }
        let journal = MovieNightCloudDirtyJournal(rootURL: resources.rootURL)
        let first = UUID(), second = UUID(), sharedID = UUID()
        let poll = try PollSyncTestSupport.poll(group: "a:b/c", actor: first, id: sharedID)
        let other = try PollSyncTestSupport.poll(group: "a/b:c", actor: first, id: sharedID)
        let a = try PollSyncTestSupport.ballot(poll: poll, member: first, answers: [])
        let b = try PollSyncTestSupport.ballot(poll: poll, member: second, answers: [])
        let c = try PollSyncTestSupport.ballot(poll: other, member: first, answers: [])
        _ = try journal.recordPolls([a], token: UUID())
        _ = try journal.recordPolls([b], token: UUID())
        _ = try journal.recordPolls([c], token: UUID())
        let restored = MovieNightCloudDirtyJournal(rootURL: resources.rootURL)
        let groupA = try restored.entriesConfirmed(groupId: poll.groupId)
        let groupB = try restored.entriesConfirmed(groupId: other.groupId)
        #expect(groupA.count == 2)
        #expect(groupB.count == 1)
        let names = Set((groupA + groupB).map(\.recordId))
        #expect(names.count == 3)
    }

    @Test func withdrawalRetainsOrderedBaselineAndOldACKCannotRemoveIt() throws {
        let resources = DataSafetyResources(component: "poll-journal-withdrawal")
        defer { try? resources.dispose() }
        let journal = MovieNightCloudDirtyJournal(rootURL: resources.rootURL)
        let member = UUID()
        let poll = try PollSyncTestSupport.poll(group: "withdrawal", actor: member)
        let pollContent = try poll.dateContent()
        let option = try #require(pollContent.options.first)
        let first = try PollSyncTestSupport.ballot(poll: poll, member: member,
            answers: [.init(optionID: option.id, decision: .yes)])
        let old = try journal.recordPolls([first], token: UUID())
        let withdrawal = try PollSyncTestSupport.ballot(poll: poll, member: member,
            previous: first.ballot, answers: [])
        let latest = try journal.recordPolls([first, withdrawal], token: UUID())
        _ = try journal.recordPolls([first, withdrawal], token: latest.token)
        try journal.removeConfirmed(recordType: .pollBallot, recordId: old.recordId,
            matchingToken: old.token, groupId: poll.groupId)
        let rows = try journal.entriesConfirmed(groupId: poll.groupId)
        #expect(rows.count == 1)
        #expect(rows.first?.token == latest.token)
        #expect(rows.first?.pollRecords?.map(\.id) == [first.id, withdrawal.id])
        let content = try withdrawal.ballot?.dateContent(for: poll)
        #expect(content?.answers.isEmpty == true)
    }

    @Test(arguments: [false, true]) func journalWriteAndReadBackFailuresRemainRepairable(readBack: Bool) throws {
        let resources = DataSafetyResources(component: "poll-journal-fault")
        defer { try? resources.dispose() }
        let files = CompletionWorkflowFaultAccess()
        let journal = MovieNightCloudDirtyJournal(rootURL: resources.rootURL, fileAccess: files.nightAccess)
        let poll = try PollSyncTestSupport.poll(group: "fault", actor: UUID())
        let record = PollSyncTestSupport.record(poll)
        files.failWrite(MovieNightCloudDirtyJournal.fileName, readBack: readBack)
        #expect(throws: (any Error).self) { _ = try journal.recordPolls([record], token: UUID()) }
        files.reset()
        let repaired = try journal.recordPolls([record], token: UUID())
        let entries = try journal.entriesConfirmed(groupId: poll.groupId)
        #expect(entries == [repaired])
        #expect(repaired.pollRecords?.count == 1)
    }

    @Test func malformedPresentPollReceiptsBlockOverwriteWithoutTouchingTheirBytes() throws {
        let resources = DataSafetyResources(component: "poll-journal-quarantine")
        defer { try? resources.dispose() }
        let journal = MovieNightCloudDirtyJournal(rootURL: resources.rootURL)
        let poll = try PollSyncTestSupport.poll(group: "quarantine", actor: UUID())
        let record = PollSyncTestSupport.record(poll)
        _ = try journal.recordPolls([record], token: UUID())
        let url = journal.journalURL(groupId: poll.groupId)
        let original = try Data(contentsOf: url)
        let json = try JSONSerialization.jsonObject(with: original) as? [[String: Any]]
        var rows = try #require(json)
        rows[0]["pollRecords"] = NSNull()
        let bytes = try JSONSerialization.data(withJSONObject: rows)
        try bytes.write(to: url)
        #expect(throws: (any Error).self) { _ = try journal.recordPolls([record], token: UUID()) }
        let after = try Data(contentsOf: url)
        #expect(after == bytes)
    }
}
