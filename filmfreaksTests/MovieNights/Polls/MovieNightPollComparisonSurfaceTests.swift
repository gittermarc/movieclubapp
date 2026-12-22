internal import CoreGraphics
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

extension MovieNightPollComparisonSurfaceTests {
    @Test func german24HourLabelsShowTheLocalLeapDayOnlyWhenItDiffers() throws {
        let berlin = try #require(TimeZone(identifier: "Europe/Berlin"))
        let newYork = try #require(TimeZone(identifier: "America/New_York"))
        let vienna = try #require(TimeZone(identifier: "Europe/Vienna"))
        let comparison = try timeComparison(zoneID: berlin.identifier, starts: [30_591_060, 30_591_315])
        let content = comparison.content
        let home = comparison.times(in: berlin)
        let away = comparison.times(in: newYork)
        let normal = home.label(for: content.options[0])
        #expect(normal.text == "Di., 29.02.2028 · 20:00 Uhr")
        #expect(normal.secondary == nil)
        #expect(normal.accessibilityLabel == "Dienstag, 29.02.2028, 20:00 Uhr")
        #expect(comparison.times(in: vienna).label(for: content.options[0]) == normal)
        let midnight = away.label(for: content.options[1])
        #expect(midnight.primary == "Mi., 01.03.2028 · 00:15 Uhr")
        #expect(midnight.primary == home.label(for: content.options[1]).primary)
        #expect(midnight.secondary == "Bei dir: Di., 29.02.2028 · 18:15 Uhr")
        #expect(midnight.accessibilityLabel.contains("Bei dir: Dienstag, 29.02.2028, 18:15 Uhr"))
        #expect(comparison.content == content)
    }

    @Test func bothBerlinOccurrencesStayDistinctInTheComparisonAndItsSpokenLabels() throws {
        let newYork = try #require(TimeZone(identifier: "America/New_York"))
        let comparison = try timeComparison(zoneID: "Europe/Berlin", starts: [30_415_710, 30_415_770])
        let times = comparison.times(in: newYork)
        let first = times.label(for: comparison.content.options[0])
        let last = times.label(for: comparison.content.options[1])
        #expect(first.primary == "So., 31.10.2027 · 02:30 Uhr (UTC+02:00)")
        #expect(last.primary == "So., 31.10.2027 · 02:30 Uhr (UTC+01:00)")
        #expect(first.secondary == "Bei dir: Sa., 30.10.2027 · 20:30 Uhr")
        #expect(last.secondary == "Bei dir: Sa., 30.10.2027 · 21:30 Uhr")
        #expect(first.accessibilityLabel.contains("UTC+02:00"))
        #expect(last.accessibilityLabel.contains("UTC+01:00"))
    }

    @Test func olderNewYorkPollKeepsItsOriginalZoneInTheConfirmedAndReopenedResult() throws {
        let berlin = try #require(TimeZone(identifier: "Europe/Berlin"))
        let newYork = try #require(TimeZone(identifier: "America/New_York"))
        let original = try timePoll(zoneID: newYork.identifier, starts: [30_426_090, 30_426_150])
        let content = try original.dateContent()
        let choice = content.options[1]
        let plan = try MovieNightPollFinalizationPlan(baseline: original, selectedOptionID: choice.id,
            actorID: original.creatorID, actorName: "Marc", memberIDs: [original.creatorID],
            ballots: [], now: PollTestSupport.now)
        let resolved = try plan.resolvedPoll(deliveryAttemptID: UUID())
        let restored = try resolved.finalizationPlan()
        let frozen = try #require(restored)
        let comparison = try MovieNightPollComparison(poll: resolved, ballots: [], members: [], ownID: nil)
        let times = MovieNightPollTimes(plan: frozen, deviceTimeZone: berlin)
        let label = times.label(for: choice)
        #expect(frozen.selectedDateOption == choice)
        #expect(frozen.resultEvent.proposedStart == choice.startDate)
        #expect(frozen.resultEvent.id == original.resultEventID)
        #expect(resolved.payload == original.payload)
        #expect(comparison.content == content && content.planningTimeZoneID == newYork.identifier)
        #expect(label == comparison.times(in: berlin).label(for: choice))
        #expect(label.primary == "So., 07.11.2027 · 01:30 Uhr (UTC-05:00)")
        #expect(label.secondary == "Bei dir: So., 07.11.2027 · 07:30 Uhr")
        #expect(times.label(for: content.options[0]).primary.contains("UTC-04:00"))
        #expect(comparison.times(in: newYork).label(for: choice).text == label.primary)
    }

    @Test func repeatedDeviceTimesAndHalfHourTransitionsUseTheirActualOffsets() throws {
        let newYork = try #require(TimeZone(identifier: "America/New_York"))
        let comparison = try timeComparison(zoneID: "UTC", starts: [30_426_090, 30_426_150])
        let times = comparison.times(in: newYork)
        #expect(times.label(for: comparison.content.options[0]).secondary?.contains("01:30 Uhr (UTC-04:00)") == true)
        #expect(times.label(for: comparison.content.options[1]).secondary?.contains("01:30 Uhr (UTC-05:00)") == true)
        let lordHowe = try #require(TimeZone(identifier: "Australia/Lord_Howe"))
        let halfHour = try timeComparison(zoneID: lordHowe.identifier, starts: [30_112_725, 30_112_755])
        let island = halfHour.times(in: lordHowe)
        #expect(island.label(for: halfHour.content.options[0]).text.contains("01:45 Uhr (UTC+11:00)"))
        #expect(island.label(for: halfHour.content.options[1]).text.contains("01:45 Uhr (UTC+10:30)"))
    }

    @Test func missingProvenanceIsExplicitlyDeviceTimeAndOpaquePollRemainsProtected() throws {
        let device = try #require(TimeZone(identifier: "America/New_York"))
        let poll = try PollTestSupport.poll()
        let instant = MovieNightPollDateOption(utcMinute: 30_591_315).startDate
        let missing = MovieNightPollTimeLabel(date: instant, planningTimeZoneID: nil, deviceTimeZone: device)
        let unknown = MovieNightPollTimeLabel(date: instant, planningTimeZoneID: "No/SuchZone", deviceTimeZone: device)
        #expect(missing == unknown)
        #expect(missing.text == "Gerätezeit: Di., 29.02.2028 · 18:15 Uhr")
        #expect(missing.accessibilityLabel.hasPrefix("Gerätezeit: Dienstag"))
        let encoded = try #require(poll.payload.cloudString)
        let damaged = encoded.replacingOccurrences(of: "Europe/Berlin", with: "No/SuchZone")
            .replacingOccurrences(of: "Europe\\/Berlin", with: "No/SuchZone")
        let opaque = MovieNightPoll(id: poll.id, groupId: poll.groupId, creatorID: poll.creatorID,
            title: poll.title, note: poll.note, createdAt: poll.createdAt, updatedAt: poll.updatedAt,
            payload: MovieNightPollPayload(cloudString: damaged), statusPayload: poll.statusPayload,
            resultEventID: poll.resultEventID, revision: poll.revision)
        #expect(opaque.issue != nil)
        #expect(throws: (any Error).self) {
            _ = try MovieNightPollComparison(poll: opaque, ballots: [], members: [], ownID: nil)
        }
        #expect(opaque.payload.cloudString == damaged)
    }

    private func timePoll(zoneID: String, starts: [Int64]) throws -> MovieNightPoll {
        let command = try MovieNightPollCommand.createDatePoll(groupID: "Zeit", creatorID: PollTestSupport.creator,
            title: "Termine", options: starts.map { MovieNightPollDateOption(utcMinute: $0) },
            planningTimeZoneID: zoneID, now: PollTestSupport.now)
        guard case .create(let poll) = command.mutation else { throw MovieNightPollError.unreadable }
        return poll
    }

    private func timeComparison(zoneID: String, starts: [Int64]) throws -> MovieNightPollComparison {
        let poll = try timePoll(zoneID: zoneID, starts: starts)
        return try MovieNightPollComparison(poll: poll, ballots: [], members: [], ownID: nil)
    }
}

extension MovieNightPollComparisonSurfaceTests {
    @Test func cardsKeepChronologicalIDsAndTheTwoOffsetsWhenRankChanges() throws {
        let poll = try timePoll(zoneID: "Europe/Berlin", starts: [30_415_770, 30_415_710])
        let member = User(id: PollTestSupport.member, name: "Alex")
        let initial = try MovieNightPollComparison(poll: poll, ballots: [], members: [member], ownID: nil)
        let dates = initial.chronologicalOptions
        #expect(dates.map(\.utcMinute) == [30_415_710, 30_415_770])
        let newVote = try ballot(poll, member: member.id, option: dates[1], decision: .yes)
        let changed = try MovieNightPollComparison(poll: poll, ballots: [newVote], members: [member], ownID: nil)
        #expect(changed.chronologicalOptions == dates)
        #expect(initial.counts[dates[0].id]?.isTied == true)
        #expect(changed.counts[dates[0].id]?.rank == 2)
        #expect(changed.evaluation?.options.first?.option.id == dates[1].id)
        let zone = try #require(TimeZone(identifier: "America/New_York"))
        let times = changed.times(in: zone)
        let first = try #require(times.label(for: dates[0]).calendarDay)
        let second = try #require(times.label(for: dates[1]).calendarDay)
        #expect(first.weekday == "Sonntag" && first.day == "31" && first.month == "Okt" && first.year == "2027")
        #expect(first.time == "02:30 Uhr (UTC+02:00)")
        #expect(second.time == "02:30 Uhr (UTC+01:00)")
        #expect(times.label(for: dates[1]).accessibilityLabel.contains("Samstag, 30.10.2027, 21:30 Uhr"))
    }

    @Test func namesakesKeepTheirOwnSavedDecisionAndIgnoredCopiesStayVisibleAsOpen() throws {
        let poll = try PollTestSupport.poll()
        let option = try poll.dateContent().options[0]
        let one = User(id: PollTestSupport.creator, name: "Alex")
        let two = User(id: PollTestSupport.member, name: "Alex")
        let three = User(id: UUID(), name: "Alex (1)")
        let yes = try ballot(poll, member: one.id, option: option, decision: .yes)
        let no = try ballot(poll, member: two.id, option: option, decision: .no)
        let other = try ballot(poll, member: two.id, option: option, decision: .maybe)
        let first = try MovieNightPollComparison(poll: poll, ballots: [yes, no],
            members: [two, one, one, three], ownID: one.id)
        let next = try MovieNightPollComparison(poll: poll, ballots: [other, yes, no],
            members: [one, two, three], ownID: one.id)
        #expect(first.members.count == 3 && first.displayName(three) == "Alex (1)")
        #expect(first.displayName(one) == "Alex (2)" && first.displayName(two) == "Alex (3)")
        #expect(next.displayName(one) == first.displayName(one) && next.displayName(two) == first.displayName(two))
        #expect(first.savedLabel(memberID: two.id, optionID: option.id) == "Passt nicht")
        #expect(next.savedLabel(memberID: one.id, optionID: option.id) == "Passt")
        #expect(next.savedLabel(memberID: two.id, optionID: option.id).contains("Nicht gewertet"))
        #expect(next.savedLabel(memberID: three.id, optionID: option.id) == "Offen")
        let totals = try #require(next.counts[option.id])
        #expect(MovieNightPollComparison.savedTotals(totals) == "1 Ja · 0 Vielleicht · 0 Nein · 2 offen")
    }
}

extension MovieNightPollComparisonSurfaceTests {
    @Test func aReflowKeepsTheVisibleChoiceInPlaceWithoutJumpingFromTheTopOrTable() {
        let first = UUID()
        let edited = UUID()
        let previous: [UUID: CGFloat] = [first: 380, edited: 540]
        let current: [UUID: CGFloat] = [first: 370, edited: 518]
        let visible = CGRect(x: 0, y: 180, width: 320, height: 400)
        let keepEdited = MovieNightPollAnswerScroll.target(previous: previous, current: current,
            visible: visible, preferred: edited)
        let keepCenter = MovieNightPollAnswerScroll.target(previous: previous, current: current,
            visible: visible, preferred: nil)
        #expect(keepEdited == 158 && keepCenter == 170)
        let top = CGRect(x: 0, y: 0, width: 320, height: 720)
        #expect(MovieNightPollAnswerScroll.target(previous: previous, current: current,
            visible: top, preferred: edited) == nil)
        #expect(MovieNightPollAnswerScroll.target(previous: previous, current: [:],
            visible: visible, preferred: edited) == nil)
        #expect(MovieNightPollAnswerScroll.target(previous: current, current: current,
            visible: visible, preferred: edited) == nil)
    }
}
