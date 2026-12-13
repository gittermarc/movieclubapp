#if DEBUG
import Foundation

extension AppShellUITestFixture {
    func prepareAcceptanceDatePoll() async throws {
        let data = AppShellUITestAcceptanceData.self
        let now = AppShellUITestClubData.now
        guard let clock = movieNightClock else { throw MovieNightPlanningError.invalidContext }
        let command = try MovieNightPollCommand.createDatePoll(groupID: Self.groupA, creatorID: Self.members[0].id,
            title: "Zusammenhängender Abnahmeabend", options: [
                .init(id: data.dateOptionID, startDate: clock.start.addingTimeInterval(-3_600)),
                .init(id: data.id(4), startDate: clock.start.addingTimeInterval(86_400))
            ], planningTimeZoneID: "UTC", pollID: data.datePollID, resultEventID: data.eventID,
            contentRevision: data.id(5), operationID: data.id(6), now: now)
        try requireAcceptance(await movieNightStore.performPoll(command, authority: acceptanceAuthority(), now: now),
            operationID: command.id)
        guard let poll = movieNightStore.pollsByGroup[Self.groupA]?.first(where: { $0.id == data.datePollID }) else {
            throw MovieNightPollError.conflict
        }
        for (index, member) in Self.members.enumerated() {
            userStore.selectedUser = member
            let answer = try MovieNightPollCommand.answer(poll: poll, baseline: nil, memberID: member.id,
                answers: [.init(optionID: data.dateOptionID, decision: .yes),
                          .init(optionID: data.id(4), decision: .maybe)],
                operationID: data.id(100 + index), now: now)
            try requireAcceptance(await movieNightStore.performPoll(answer, authority: acceptanceAuthority(), now: now),
                operationID: answer.id)
        }
        userStore.selectedUser = Self.members[0]
    }

    func prepareAcceptanceScheduledEvent() async throws {
        let data = AppShellUITestAcceptanceData.self
        let now = AppShellUITestClubData.now
        guard let clock = movieNightClock,
              let poll = movieNightStore.pollsByGroup[Self.groupA]?.first(where: { $0.id == data.datePollID }) else {
            throw MovieNightPollError.conflict
        }
        let plan = try MovieNightPollFinalizationPlan(baseline: poll, selectedOptionID: data.dateOptionID,
            actorID: Self.members[0].id, actorName: Self.members[0].name,
            memberIDs: Set(Self.members.map(\.id)), ballots: movieNightStore.pollBallotsByGroup[Self.groupA] ?? [],
            operationID: data.id(7), now: now)
        try requireAcceptance(await movieNightStore.finalizePoll(plan, authority: acceptanceAuthority(), now: now),
            operationID: plan.operationID)
        try await answerAcceptanceMembers(operationBase: 110)
        let move = MovieNightEventChange(operationID: data.id(8), baseline: try acceptanceEvent(),
            proposedStart: clock.start, requestedAt: now)
        try requireAcceptance(await movieNightStore.apply(move, authority: acceptanceAuthority()), operationID: move.operationID)
        let moved = try acceptanceEvent()
        let oldResponses = movieNightStore.responses(for: Self.groupA, eventId: moved.id)
        guard oldResponses.count == Self.members.count,
              oldResponses.allSatisfy({ MovieNightEffectiveResponses.project(event: moved, response: $0).validity == .needsAnswer }) else {
            throw MovieNightPlanningError.conflict
        }
        try await answerAcceptanceMembers(operationBase: 120)
        let establish = MovieNightEventChange(operationID: data.id(9), baseline: try acceptanceEvent(),
            scheduling: .establish, requestedAt: now)
        try requireAcceptance(await movieNightStore.establish(establish, authority: acceptanceAuthority()),
            operationID: establish.operationID)
    }

    private func answerAcceptanceMembers(operationBase: Int) async throws {
        for (index, member) in Self.members.enumerated() {
            userStore.selectedUser = member
            let event = try acceptanceEvent()
            let answer = try MovieNightAnswerChange(operationID: AppShellUITestAcceptanceData.id(operationBase + index),
                term: event.termIdentity(), userID: member.id, userName: member.name,
                decision: .accepted,
                expectedResponse: movieNightStore.response(for: Self.groupA, eventId: event.id, userId: member.id),
                requestedAt: AppShellUITestClubData.now)
            try requireAcceptance(await movieNightStore.answer(answer, authority: acceptanceAuthority()),
                operationID: answer.operationID)
        }
        userStore.selectedUser = Self.members[0]
    }
}
#endif
