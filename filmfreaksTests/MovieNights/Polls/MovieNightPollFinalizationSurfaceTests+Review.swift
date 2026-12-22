import Foundation
import Testing
@testable import filmfreaks

extension MovieNightPollFinalizationSurfaceTests {
    @Test func cancelWritesNothingAndOldConfirmationCannotSendANewerChoice() async throws {
        try await withPlanningFixture { f in
            let poll = try await seed(f)
            let options = try poll.dateContent().options
            let model = model(poll, f)
            #expect(model.comparison?.evaluation?.options.allSatisfy { $0.rank == 1 && $0.isTied } == true)
            #expect(model.selectedOptionID == nil && !model.canConfirm)
            let before = try await f.local.loadConfirmed()
            model.select(options[0].id)
            let prepared = model.prepareConfirmation()
            try #require(prepared)
            let first = try #require(model.submission)
            model.cancelConfirmation()
            #expect(model.submission == nil && model.selectedOptionID == options[0].id)
            #expect(model.canSelect && model.protectsDismissal)
            model.select(options[1].id)
            let replaced = model.prepareConfirmation()
            try #require(replaced)
            let second = try #require(model.submission)
            #expect(first.operationID != second.operationID && second.selectedOptionID == options[1].id)
            await model.save(confirmedOperationID: first.operationID)
            let unchanged = try await f.local.loadConfirmed()
            #expect(unchanged == before && model.outcome == nil && model.submission == second)
        }
    }

    @Test func aVoteDuringConfirmationRequiresExplicitRefreshEvenAfterARoundTrip() async throws {
        try await withPlanningFixture { f in
            let poll = try await seed(f)
            let options = try poll.dateContent().options
            let model = model(poll, f)
            model.select(options[1].id)
            let prepared = model.prepareConfirmation()
            try #require(prepared)
            let original = try #require(model.submission)
            let ballot = try PollTestSupport.ballot(poll: poll, memberID: f.namesake.id)
            f.nights.pollBallotsByGroup[f.group] = [ballot]
            f.nights.pollBallotsByGroup[f.group] = []
            await model.save()
            #expect(model.submission == nil && model.requiresReview && model.canRefresh)
            #expect(model.comparison?.evaluation == original.evaluation && !model.canConfirm)
            let unchanged = try await f.local.loadConfirmed()
            #expect(unchanged.pollFinalizations.isEmpty && unchanged.eventsByGroup[f.group] == [f.event])

            let fail: AppRefreshAction = { _, context in AppRefreshResult(context: context, status: .failed) }
            await model.refresh(fail)
            #expect(model.requiresReview && !model.canConfirm)
            try await PollFinalizationTestSupport.vote(f, poll: poll, optionID: options[0].id, decision: .yes)
            let reload: AppRefreshAction = { _, context in AppRefreshResult(context: context, status: .localOnly) }
            await model.refresh(reload)
            #expect(!model.requiresReview && model.canSelect && model.submission == nil)
            #expect(model.comparison?.counts[options[0].id]?.yes == 1)
            #expect(model.comparison?.counts[options[1].id]?.rank == 2)
            model.select(options[1].id)
            let checked = model.prepareConfirmation()
            try #require(checked)
            let revised = try #require(model.submission)
            #expect(revised.operationID != original.operationID && revised.evaluation != original.evaluation)
            await model.save(confirmedOperationID: revised.operationID)
            #expect(model.outcome == .confirmed(revised.operationID) && model.isComplete)
            let saved = try await f.local.loadConfirmed()
            let events = saved.eventsByGroup[f.group]?.filter { $0.id == poll.resultEventID }
            #expect(events == [revised.resultEvent] && events?.first?.proposedStart == options[1].startDate)
            #expect(saved.pollFinalizations.count == 1 && saved.pollFinalizations.first?.plan == revised)
            #expect(saved.responsesByGroup[f.group]?.isEmpty ?? true)
        }
    }

    @Test func changedInvitationRequiresANewReadAndOnlyItsNewNoteCanReachTheEvent() async throws {
        try await withPlanningFixture { f in
            let poll = try await seed(f)
            let option = try PollFinalizationTestSupport.option(poll)
            let model = model(poll, f)
            model.select(option.id)
            let prepared = model.prepareConfirmation()
            try #require(prepared)
            let command = try MovieNightPollCommand.updateInformation(baseline: poll,
                title: "Neuer Titel", note: "Popcorn mitbringen", now: PollTestSupport.now)
            let outcome = await f.nights.performPoll(command, authority: f.planningAuthority(), now: PollTestSupport.now)
            try #require(outcome == .confirmed(command.id))
            await model.save()
            #expect(model.requiresReview && model.submission == nil && model.baseline == poll)
            let reload: AppRefreshAction = { _, context in AppRefreshResult(context: context, status: .localOnly) }
            await model.refresh(reload)
            #expect(model.baseline.title == "Neuer Titel" && model.submission == nil)
            model.select(option.id)
            let checked = model.prepareConfirmation()
            try #require(checked)
            let plan = try #require(model.submission)
            #expect(plan.resultEvent.note == "Neuer Titel\n\nPopcorn mitbringen")
            #expect(plan.resultEvent.suggestedMovie == nil && plan.resultEvent.id == poll.resultEventID)
            let disk = try await f.local.loadConfirmed()
            #expect(disk.pollFinalizations.isEmpty)
        }
    }

    @Test func rosterRoundTripOrConfirmedPermissionLossBlocksAPreparedChoice() async throws {
        for changeRoster in [true, false] {
            try await withPlanningFixture { f in
                let poll = try await seed(f)
                let option = try PollFinalizationTestSupport.option(poll)
                let model = model(poll, f)
                model.select(option.id)
                let prepared = model.prepareConfirmation()
                try #require(prepared)
                if changeRoster {
                    let members = f.users.users
                    f.users.users = [f.member]
                    f.users.users = members
                } else {
                    f.control.accessError = MovieNightPlanningError.permissionDenied
                }
                await model.save()
                f.control.accessError = nil
                #expect(!model.canConfirm && !model.canSelect && !model.canRefresh)
                if changeRoster { #expect(!model.isCurrent && model.requiresReview) }
                else { #expect(model.permissionWasDenied && model.outcome == .permissionDenied) }
                let saved = try await f.local.loadConfirmed()
                #expect(saved.pollFinalizations.isEmpty && saved.eventsByGroup[f.group] == [f.event])
            }
        }
    }
}
