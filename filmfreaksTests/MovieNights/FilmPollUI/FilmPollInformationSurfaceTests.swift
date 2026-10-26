import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct FilmPollInformationSurfaceTests {
    @Test func unverifiedCompletionPredicateFailureBlocksBothBallotAndInformationEdits() async throws {
        try await withPlanningFixture { f in
            let poll = try await FilmPollTestSupport.seed(f)
            let ballot = FilmPollUISupport.ballot(poll, f)
            let info = information(poll, f)
            f.nights.planningIsBlocked = { _, _ in throw MovieNightPlanningError.storage }
            #expect(!ballot.canEdit && !ballot.canSave && ballot.currentIssue != nil)
            #expect(!info.canEdit && !info.canCancel && info.availabilityIssue != nil)
            ballot.chooseNoFavorites()
            info.setTitle("Blocked change")
            #expect(await ballot.save() == nil)
            await info.save(cancel: true)
            let snapshot = try await f.local.loadConfirmed()
            #expect(snapshot.pollRecords.count == 1)
            #expect(snapshot.pollsByGroup[f.group] == [poll])
        }
    }

    @Test func creatorInformationEditsKeepPublishedCandidatesSourceAndExistingVotes() async throws {
        try await withPlanningFixture { f in
            let poll = try await FilmPollTestSupport.seed(f)
            let ballot = FilmPollUISupport.ballot(poll, f)
            let option = try poll.filmContent().options[0]
            ballot.toggleFavorite(option.id)
            _ = await ballot.save()
            let before = try await f.local.loadConfirmed()
            let model = information(poll, f)
            model.setTitle("Vollständiger neuer Titel")
            model.setNote("Unsere gemeinsame Notiz")
            #expect(model.canSave && model.canCancel)
            await model.save()
            #expect(model.isComplete)
            let saved = try await f.local.loadConfirmed()
            let edited = try #require(saved.pollsByGroup[f.group]?.first)
            #expect(edited.title == "Vollständiger neuer Titel" && edited.note == "Unsere gemeinsame Notiz")
            #expect(edited.payload == poll.payload && edited.resultEventID == poll.resultEventID)
            #expect(saved.pollBallotsByGroup == before.pollBallotsByGroup)
            #expect(saved.eventsByGroup == before.eventsByGroup)
            #expect(saved.presetsByGroup == before.presetsByGroup)
        }
    }

    @Test func foreignCreatorIsBlockedAndExplicitCancellationRetainsHistoryWithoutSavingText() async throws {
        try await withPlanningFixture { f in
            let poll = try await FilmPollTestSupport.seed(f)
            f.users.selectedUser = f.namesake
            let foreign = information(poll, f)
            #expect(!foreign.canEdit && !foreign.canCancel)
            await foreign.save(cancel: true)
            #expect(foreign.submission == nil)
            f.users.selectedUser = f.member
            let creator = information(poll, f)
            creator.setNote("This unsaved text is separate from cancellation")
            await creator.save(cancel: true)
            #expect(creator.isComplete)
            let saved = try await f.local.loadConfirmed()
            let cancelled = try #require(saved.pollsByGroup[f.group]?.first)
            let status = try cancelled.status()
            #expect(status == .cancelled && cancelled.payload == poll.payload && cancelled.note == poll.note)
            #expect(saved.eventsByGroup[f.group] == [f.event])
            let ballot = FilmPollUISupport.ballot(cancelled, f)
            #expect(ballot.currentPoll == cancelled && !ballot.canEdit && !ballot.canSave)
        }
    }

    @Test func conflictingInformationRequiresExplicitReviewAndRetainsLocalText() async throws {
        try await withPlanningFixture { f in
            let poll = try await FilmPollTestSupport.seed(f)
            let model = information(poll, f)
            model.setTitle("Mein ungespeicherter Titel")
            let remote = try MovieNightPollCommand.updateInformation(baseline: poll,
                title: "Anderer Gerätestand", note: "Neue Notiz", now: PollTestSupport.now)
            _ = await f.nights.performPoll(remote, authority: f.planningAuthority(), now: PollTestSupport.now)
            #expect(model.requiresReview && !model.canSave)
            #expect(model.title == "Mein ungespeicherter Titel")
            model.reviewLatest()
            #expect(model.canSave && !model.requiresReview)
            await model.save()
            let saved = try await f.local.loadConfirmed()
            #expect(saved.pollsByGroup[f.group]?.first?.title == "Mein ungespeicherter Titel")
            #expect(saved.pollsByGroup[f.group]?.first?.payload == poll.payload)
        }
    }

    private func information(_ poll: MovieNightPoll, _ f: CompletionWorkflowFixture) -> MovieNightPollInfoModel {
        MovieNightPollInfoModel(poll: poll, authority: f.planningAuthority(), nights: f.nights,
            makeAuthority: { f.planningAuthority() }, now: { PollTestSupport.now },
            perform: { command, authority in
                await f.nights.performPoll(command, authority: authority, now: PollTestSupport.now)
            })
    }
}
