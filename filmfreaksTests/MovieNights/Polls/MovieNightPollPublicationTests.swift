import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightPollPublicationTests {
    @Test func reviewAndInvitationAreLocalAndReturningKeepsTheMonthAndEveryStart() async throws {
        try await withPlanningFixture { f in
            let model = makeModel(f)
            let before = try await f.local.loadConfirmed()
            selectDates(model)
            let id = try #require(model.draft.options.first?.id)
            model.openTime(id)
            model.updateTime(.init(hour: 19, minute: 47))
            model.commitTime()
            let month = MovieNightPollDay(year: 2099, month: 3, day: 1)
            model.browse(month)
            let draft = model.draft
            #expect(model.canReview && !model.canSave)
            await model.save()
            #expect(model.submission == nil)
            model.beginReview()
            #expect(model.isReviewing && model.canSave && model.draft.effectiveInvitation.title == "Filmabend im Januar")
            model.remove(id)
            model.setInvitationEditing(true)
            #expect(model.blocksHandoff && !model.canSave)
            let invalid = model.applyInvitation(.init(title: " "))
            model.changeDates()
            await model.save()
            #expect(!invalid && model.isReviewing && model.submission == nil)
            model.setInvitationEditing(false)
            #expect(model.draft == draft)
            model.setInvitationEditing(true)
            let accepted = model.applyInvitation(.init(note: "Pizza\nund Popcorn"))
            model.setInvitationEditing(false)
            model.changeDates()
            #expect(accepted && !model.isReviewing && model.month == month)
            #expect(model.draft.options == draft.options && model.draft.sharedTime == draft.sharedTime)
            model.tap(month)
            model.beginReview()
            #expect(model.draft.effectiveInvitation.title == "Nächster Filmabend")
            model.setInvitationEditing(true)
            let edited = model.applyInvitation(.init(title: "Unser Kino", note: model.draft.invitation.note))
            model.setInvitationEditing(false)
            model.changeDates()
            model.tap(month)
            model.beginReview()
            #expect(edited && model.draft.effectiveInvitation.title == "Unser Kino")
            #expect(model.draft.options == draft.options)
            let after = try await f.local.loadConfirmed()
            #expect(after == before && model.submission == nil)
            let preview = model.draft.effectiveInvitation
            await model.save()
            let published = try #require(model.takePublishedPoll())
            #expect(published.title == preview.title && published.note == "Pizza\nund Popcorn")
            let content = try published.dateContent()
            #expect(content.options == draft.options.map(\.value))
        }
    }

    @Test func doubleTapWithRealReceiptOpensExactlyOnceOnlyForOneMatchingProjection() async throws {
        try await withPlanningFixture { f in
            let model = makeModel(f)
            selectDates(model)
            model.beginReview()
            let gate = SnapshotBuildTestGate()
            f.control.accessGate = gate
            let first = Task { await model.save() }
            try await dataSafetyEventually("Die Veröffentlichung wartet auf den Schreibzugang.") { gate.isHolding }
            await model.save()
            #expect(model.takePublishedPoll() == nil)
            gate.release()
            await first.value
            f.control.accessGate = nil
            let snapshot = try await f.local.loadConfirmed()
            let record = try #require(snapshot.pollRecords.first)
            let poll = try #require(record.poll)
            #expect(snapshot.pollRecords.count == 1 && record.id != model.pollID)
            #expect(poll.id == model.pollID && poll.resultEventID == model.resultEventID)
            #expect(poll.title == "Filmabend im Januar" && poll.note == nil)
            #expect(snapshot.pollBallotsByGroup[f.group]?.isEmpty ?? true)
            #expect(snapshot.eventsByGroup[f.group] == [f.event])
            f.nights.pollRecords = []
            #expect(model.takePublishedPoll() == nil)
            f.nights.pollRecords = [record]
            f.nights.pollsByGroup[f.group] = []
            #expect(model.isComplete && !model.canSave && model.takePublishedPoll() == nil)
            f.nights.pollsByGroup[f.group] = [poll, poll]
            #expect(model.takePublishedPoll() == nil)
            var replacement = poll
            replacement.title = "Fremder Stand"
            f.nights.pollsByGroup[f.group] = [replacement]
            #expect(model.takePublishedPoll() == nil)
            f.nights.pollsByGroup[f.group] = [poll]
            let opened = model.takePublishedPoll()
            #expect(opened == poll && model.takePublishedPoll() == nil)
        }
    }

    @Test func missingReceiptWrongOperationConflictAndStaleProfileNeverNavigate() async throws {
        try await withPlanningFixture { f in
            for scenario in 0..<3 {
                let model = MovieNightPollCreateModel(authority: f.planningAuthority(), nights: f.nights,
                    makeAuthority: { f.planningAuthority() }, now: { PollTestSupport.now },
                    perform: { command, _ in
                        switch scenario {
                        case 0: return .confirmed(command.id)
                        case 1: return .acceptedPendingSync(command.pollID)
                        default: return .conflict("Fremde Änderung")
                        }
                    })
                selectDates(model)
                model.beginReview()
                await model.save()
                #expect(model.isComplete == (scenario == 0))
                #expect(!model.canSave && model.takePublishedPoll() == nil)
            }
            let model = makeModel(f)
            selectDates(model)
            model.beginReview()
            await model.save()
            try #require(model.isComplete)
            f.users.selectedUser = f.namesake
            f.users.selectedUser = f.member
            #expect(!model.isCurrent && model.takePublishedPoll() == nil)
        }
    }

    private func makeModel(_ f: CompletionWorkflowFixture) -> MovieNightPollCreateModel {
        MovieNightPollCreateModel(authority: f.planningAuthority(), nights: f.nights,
            makeAuthority: { f.planningAuthority() }, now: { PollTestSupport.now })
    }

    private func selectDates(_ model: MovieNightPollCreateModel) {
        model.tap(.init(year: 2099, month: 1, day: 9))
        model.tap(.init(year: 2099, month: 1, day: 16))
    }
}
