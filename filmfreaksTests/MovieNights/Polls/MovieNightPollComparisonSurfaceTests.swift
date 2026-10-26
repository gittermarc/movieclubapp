import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightPollComparisonSurfaceTests {
    @Test func tiedOptionsHaveIdenticalRankAndCurrentNamesWithoutHistoricalParticipants() throws {
        let poll = try PollTestSupport.poll()
        let options = try poll.dateContent().options
        let departedID = UUID()
        let newID = UUID()
        let first = try ballot(poll, member: PollTestSupport.creator, option: options[0], decision: .yes)
        let second = try ballot(poll, member: PollTestSupport.member, option: options[1], decision: .yes)
        let departed = try ballot(poll, member: departedID, option: options[0], decision: .yes)
        let users = [User(id: PollTestSupport.creator, name: "Aktueller Name"),
                     User(id: PollTestSupport.member, name: "Zweites Mitglied"), User(id: newID, name: "Neu")]
        let comparison = try MovieNightPollComparison(poll: poll, ballots: [first, second, departed],
            members: users, ownID: PollTestSupport.creator)
        let evaluation = try #require(comparison.evaluation)
        let allOptionsAreTied = evaluation.options.allSatisfy { $0.isTied }
        #expect(evaluation.options.map(\.rank) == [1, 1])
        #expect(allOptionsAreTied)
        #expect(evaluation.options.allSatisfy { $0.yes == 1 && $0.open == 2 })
        #expect(comparison.historicalMemberCount == 1)
        #expect(comparison.members.count == 3)
        #expect(comparison.members.contains { $0.id == PollTestSupport.creator && $0.name == "Aktueller Name" })
        #expect(!comparison.members.contains { $0.id == departedID })
        #expect(comparison.decision(memberID: newID, optionID: options[0].id) == nil)
        #expect(MovieNightPollComparison.label(nil) == "Offen")
        #expect(MovieNightPollComparison.summary(evaluation.options[0]).contains("2 offen"))
    }

    @Test func ambiguousOwnCopiesAndForeignGroupBallotsAreNotCountedOrMerged() throws {
        let poll = try PollTestSupport.poll()
        let options = try poll.dateContent().options
        let yes = try ballot(poll, member: PollTestSupport.creator, option: options[0], decision: .yes)
        let no = try ballot(poll, member: PollTestSupport.creator, option: options[1], decision: .no)
        let otherGroup = try PollTestSupport.poll(groupID: "other-group", id: poll.id)
        let foreign = try PollTestSupport.ballot(poll: otherGroup, memberID: PollTestSupport.member)
        let users = [User(id: PollTestSupport.creator, name: "Ich"), User(id: PollTestSupport.member, name: "Mitglied")]
        let projection = try MovieNightPollComparison(poll: poll, ballots: [yes, no, foreign],
            members: users, ownID: PollTestSupport.creator)
        let evaluation = try #require(projection.evaluation)
        #expect(evaluation.ignoredMembers == [PollTestSupport.creator])
        #expect(evaluation.options.allSatisfy { $0.open == 2 && $0.yes == 0 && $0.no == 0 })
        #expect(projection.decision(memberID: PollTestSupport.creator, optionID: options[0].id) == nil)
        #expect(projection.historicalMemberCount == 0)
    }

    @Test func readonlySessionCannotSetForeignAnswers() async throws {
        try await withPlanningFixture { f in
            let command = try MovieNightPollCommand.createDatePoll(groupID: f.group, creatorID: f.member.id,
                title: "Nur lesen", options: [.init(utcMinute: 30_000_060), .init(utcMinute: 30_000_120)],
                planningTimeZoneID: "Europe/Berlin", now: PollTestSupport.now)
            _ = await f.nights.performPoll(command, authority: f.planningAuthority(), now: PollTestSupport.now)
            let poll = try #require(f.nights.pollsByGroup[f.group]?.first)
            let options = try poll.dateContent().options
            let readonly = MovieNightPollBallotModel(poll: poll, authority: nil, makeAuthority: { nil },
                nights: f.nights, users: f.users, now: { PollTestSupport.now })
            readonly.set(.yes, for: options[0].id)
            #expect(readonly.answers.isEmpty && !readonly.canSave)
            #expect(await readonly.save() == nil)
            #expect(f.nights.pollBallotsByGroup[f.group]?.isEmpty ?? true)
        }
    }

    private func ballot(_ poll: MovieNightPoll, member: UUID, option: MovieNightPollDateOption,
                        decision: MovieNightPollDecision) throws -> MovieNightPollBallot {
        let command = try MovieNightPollCommand.answer(poll: poll, baseline: nil, memberID: member,
            answers: [.init(optionID: option.id, decision: decision)], now: PollTestSupport.now)
        guard case .ballot(_, _, let ballot) = command.mutation else { throw MovieNightPollError.unreadable }
        return ballot
    }
}
