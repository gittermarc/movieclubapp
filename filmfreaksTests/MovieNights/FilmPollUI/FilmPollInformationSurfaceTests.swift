import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct FilmPollInformationSurfaceTests {
    @Test func existingInvitationUsesOnlyStoredTextAndPreservesEmptyAndMissingNotes() async throws {
        try await withPlanningFixture { f in
            let poll = try await FilmPollTestSupport.seed(f)
            let before = try await f.local.loadConfirmed()
            let notes: [String?] = [nil, "", "Erste Zeile\n\nZweite Zeile 🎞️"]
            for note in notes {
                var existing = poll
                existing.title = "Filmwahl am 3. April"
                existing.note = note
                f.nights.pollsByGroup[f.group] = [existing]
                let info = information(existing, f)
                #expect(info.invitation.title == existing.title && info.effectiveInvitation.note == note)
                #expect(!info.hasChanges && !info.canSave && info.canCancel)
                info.setInvitationEditing(true)
                #expect(info.protectsDismissal && !info.canCancel && !info.canSave)
                await info.save(cancel: true)
                let automatic = info.applyInvitation(.init())
                let empty = info.applyInvitation(.init(title: " \n"))
                #expect(!automatic && !empty && info.title == existing.title && info.submission == nil)
                let unchanged = info.applyInvitation(info.invitation)
                info.setInvitationEditing(false)
                #expect(unchanged && !info.hasChanges && !info.protectsDismissal)
                let applied = apply(to: info, title: "Andere Überschrift")
                #expect(applied && info.canSave && info.effectiveInvitation.note == note)
            }
            let untouched = try await f.local.loadConfirmed()
            #expect(untouched == before)
        }
    }

    @Test func unreadablePollAndRetiredMembershipRemainReadOnlyAfterRestoration() async throws {
        try await withPlanningFixture { f in
            let poll = try await FilmPollTestSupport.seed(f)
            var unreadable = poll
            unreadable.schemaVersion = 99
            f.nights.pollsByGroup[f.group] = [unreadable]
            let old = information(unreadable, f)
            #expect(!old.canEdit && !old.canCancel && old.availabilityIssue != nil)
            f.nights.pollsByGroup[f.group] = [poll]
            old.reviewLatest()
            let refused = apply(to: old, title: "Kein Überschreiben des Altbestands")
            #expect(!refused && !old.canEdit && !old.canSave && old.title == poll.title)

            let info = information(poll, f)
            info.setInvitationEditing(true)
            f.users.selectedUser = f.namesake
            f.users.selectedUser = f.member
            let accepted = info.applyInvitation(.init(title: "Verspätete Änderung"))
            #expect(!accepted && info.isEditingInvitation && info.protectsDismissal)
            info.setInvitationEditing(false)
            #expect(!info.canEdit && !info.canSave && !info.canCancel && info.title == poll.title)
            await info.save(cancel: true)
            let saved = try await f.local.loadConfirmed()
            #expect(saved.pollRecords.count == 1 && saved.pollsByGroup[f.group] == [poll])
        }
    }

    @Test func unverifiedCompletionPredicateFailureBlocksBothBallotAndInformationEdits() async throws {
        try await withPlanningFixture { f in
            let poll = try await FilmPollTestSupport.seed(f)
            let ballot = FilmPollUISupport.ballot(poll, f)
            let info = information(poll, f)
            let expired = MovieNightPollInfoModel(poll: poll, authority: f.planningAuthority(),
                nights: f.nights, makeAuthority: { nil }, now: { PollTestSupport.now })
            let prepared = apply(to: expired, title: "Kein Rückgriff auf das frühere Schreibrecht")
            #expect(prepared)
            await expired.save()
            #expect(expired.outcome == .invalidContext && expired.submission == nil && expired.hasChanges)
            f.nights.planningIsBlocked = { _, _ in throw MovieNightPlanningError.storage }
            #expect(!ballot.canEdit && !ballot.canSave && ballot.currentIssue != nil)
            #expect(!info.canEdit && !info.canCancel && info.availabilityIssue != nil)
            ballot.chooseNoFavorites()
            let applied = apply(to: info, title: "Blocked change")
            #expect(!applied && info.title == poll.title)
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
            let applied = apply(to: model, title: "Vollständiger neuer Titel", note: "Unsere gemeinsame Notiz")
            #expect(applied)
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
            let applied = apply(to: creator, note: "This unsaved text is separate from cancellation")
            #expect(applied && creator.hasChanges)
            await creator.save(cancel: true)
            #expect(creator.isComplete)
            let saved = try await f.local.loadConfirmed()
            let cancelled = try #require(saved.pollsByGroup[f.group]?.first)
            let status = try cancelled.status()
            #expect(status == .cancelled && cancelled.payload == poll.payload && cancelled.note == poll.note)
            #expect(saved.eventsByGroup[f.group] == [f.event])
            let ballot = FilmPollUISupport.ballot(cancelled, f)
            #expect(ballot.currentPoll == cancelled && !ballot.canEdit && !ballot.canSave)
            let history = information(cancelled, f)
            history.setInvitationEditing(true)
            #expect(!history.isEditingInvitation && !history.canCancel && !history.canSave)
        }
    }

    @Test func conflictingInformationRequiresExplicitReviewAndRetainsLocalText() async throws {
        try await withPlanningFixture { f in
            let poll = try await FilmPollTestSupport.seed(f)
            let model = information(poll, f)
            let applied = apply(to: model, title: "Mein ungespeicherter Titel")
            #expect(applied)
            f.nights.pollsByGroup[f.group] = []
            #expect(!model.canSave && !model.canEdit && model.protectsDismissal)
            #expect(model.title == "Mein ungespeicherter Titel" && model.availabilityIssue != nil)
            f.nights.pollsByGroup[f.group] = [poll]
            #expect(model.requiresReview && !model.canSave && !model.canCancel)
            model.reviewLatest()
            #expect(model.canSave)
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

    private func apply(to model: MovieNightPollInfoModel, title: String? = nil, note: String? = nil) -> Bool {
        model.setInvitationEditing(true)
        defer { model.setInvitationEditing(false) }
        return model.applyInvitation(.init(title: title ?? model.title, note: note ?? model.note))
    }

    private func information(_ poll: MovieNightPoll, _ f: CompletionWorkflowFixture) -> MovieNightPollInfoModel {
        MovieNightPollInfoModel(poll: poll, authority: f.planningAuthority(), nights: f.nights,
            makeAuthority: { f.planningAuthority() }, now: { PollTestSupport.now },
            perform: { command, authority in
                await f.nights.performPoll(command, authority: authority, now: PollTestSupport.now)
            })
    }
}
