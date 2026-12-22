import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightPollFormModelTests {
    @Test func defaultAndExplicitZonesStartCleanAndOnlyWallTimeEditsResetAnOccurrence() async throws {
        try await withPlanningFixture { f in
            let model = MovieNightPollCreateModel(authority: f.planningAuthority(), nights: f.nights,
                makeAuthority: { f.planningAuthority() }, now: { PollTestSupport.now })
            let utc = MovieNightPollCreateModel(authority: f.planningAuthority(), nights: f.nights,
                makeAuthority: { f.planningAuthority() }, planningTimeZoneID: "UTC", now: { PollTestSupport.now })
            #expect(model.draft.planningTimeZoneID == "Europe/Berlin" && utc.draft.planningTimeZoneID == "UTC")
            #expect(!model.hasChanges && !model.protectsDismissal && !utc.hasChanges && !utc.protectsDismissal)
            let day = MovieNightPollDay(year: 2027, month: 10, day: 31)
            model.tap(day)
            let id = try #require(model.draft.options.first?.id)
            model.tap(.init(year: 2099, month: 6, day: 2))
            model.edit { $0.invitation.title = "Unser nächster Filmabend" }
            model.openTime(id)
            model.updateTime(.init(hour: 2, minute: 30))
            model.commitTime()
            let issue = try #require(model.timeSession?.issue)
            #expect(!model.canSave && issue.candidates.count == 2)
            model.choose(.last, for: issue)
            model.commitTime()
            model.edit { $0.invitation.note = "Zeitumstellung" }
            model.beginReview()
            #expect(model.canSave && model.draft.options.first?.occurrence == .last)
            model.changeDates()
            model.openTime(id)
            model.commitTime()
            let renewed = try #require(model.timeSession?.issue)
            model.choose(.first, for: renewed)
            model.updateTime(.init(hour: 2, minute: 31))
            #expect(!model.canSave && model.timeSession?.occurrences.isEmpty == true)
            model.commitTime()
            let updated = try #require(model.timeSession?.issue)
            model.choose(.last, for: renewed)
            #expect(model.timeSession?.occurrences.isEmpty == true)
            model.choose(.first, for: updated)
            model.commitTime()
            model.beginReview()
            #expect(model.canSave && model.draft.options.first?.id == id)
            await model.save()
            let disk = try await f.local.loadConfirmed()
            let poll = try #require(disk.pollsByGroup[f.group]?.first)
            let content = try poll.dateContent()
            #expect(content.planningTimeZoneID == "Europe/Berlin")
            #expect(content.options.first?.utcMinute == 30_415_711)
        }
    }

    @Test func expirationDuringAccessVerificationRejectsTheWriteAndAllowsCorrection() async throws {
        try await withPlanningFixture { f in
            let clock = AcceptanceJourneyClock()
            let model = MovieNightPollCreateModel(authority: f.planningAuthority(), nights: f.nights,
                makeAuthority: { f.planningAuthority() }, now: { clock.now })
            fill(model)
            let draft = model.draft
            let first = try #require(draft.options.first?.value)
            clock.now = first.startDate.addingTimeInterval(-1)
            #expect(model.canSave)
            let gate = SnapshotBuildTestGate()
            f.control.accessGate = gate
            let save = Task { await model.save() }
            try await dataSafetyEventually("Die Zulassung muss auf die Freigabe warten.") { gate.isHolding }
            clock.now = first.startDate
            gate.release()
            await save.value
            f.control.accessGate = nil
            let disk = try await f.local.loadConfirmed()
            #expect(disk.pollRecords.isEmpty)
            #expect(disk.pollsByGroup[f.group]?.isEmpty ?? true)
            #expect(model.canEdit && !model.canSave && model.submission == nil)
            #expect(model.message?.contains("Zukunft") == true && model.draft == draft)
            model.changeDates()
            model.openTime(first.id)
            model.updateTime(.init(hour: 19, minute: 31))
            model.commitTime()
            model.beginReview()
            #expect(model.canSave)
            await model.save()
            let saved = try await f.local.loadConfirmed()
            #expect(model.isComplete && saved.pollRecords.count == 1)
            #expect(saved.pollRecords.first?.pollID == model.pollID)
        }
    }

    @Test func readBackRetryAfterExpiryConfirmsTheExactOriginalReceipt() async throws {
        try await withPlanningFixture { f in
            let clock = AcceptanceJourneyClock()
            let model = MovieNightPollCreateModel(authority: f.planningAuthority(), nights: f.nights,
                makeAuthority: { f.planningAuthority() }, now: { clock.now })
            fill(model)
            f.files.failWrite("movieNights.json", readBack: true)
            await model.save()
            let command = try #require(model.submission)
            let content = try command.targetPoll.dateContent()
            clock.now = try #require(content.options.first?.startDate)
            #expect(model.needsStorageRetry && model.canSave && !model.canEdit)
            await model.save()
            let disk = try await f.local.loadConfirmed()
            #expect(model.isComplete && model.submission == command)
            #expect(disk.pollRecords.count == 1 && disk.pollRecords.first?.command == command)
            #expect(disk.pollsByGroup[f.group]?.count == 1)
        }
    }

    @Test func emptyAndAbandonedCreationNeverWriteAndAConfirmedCreationCannotBeRepeated() async throws {
        try await withPlanningFixture { f in
            let model = createModel(f)
            let before = try await f.local.loadConfirmed()
            #expect(!model.canSave && !model.hasChanges)
            await model.save()
            let unchanged = try await f.local.loadConfirmed()
            #expect(unchanged == before)
            fill(model)
            #expect(model.canSave && model.hasChanges)
            await model.save()
            #expect(model.isComplete && !model.canSave && !model.protectsDismissal)
            let operation = try #require(model.submission?.id)
            let published = try #require(model.takePublishedPoll())
            #expect(published.id == model.pollID && published.id != operation)
            #expect(published.resultEventID == model.resultEventID && published.groupId == f.group)
            #expect(model.takePublishedPoll() == nil)
            await model.save()
            let stored = try await f.local.loadConfirmed()
            #expect(stored.pollsByGroup[f.group]?.count == 1)
            #expect(stored.pollRecords.count == 1 && stored.pollRecords.first?.id == operation)
            #expect(stored.pollBallotsByGroup[f.group]?.isEmpty ?? true)
            #expect(model.takePublishedPoll() == nil)
            #expect(stored.eventsByGroup[f.group] == [f.event])
            #expect(f.movies.movies == [f.watched] && f.movies.backlogMovies == [f.backlog])
        }
    }

    @Test func readBackFailureKeepsExactInputAndCommandUntilSameOperationIsConfirmed() async throws {
        try await withPlanningFixture { f in
            let model = createModel(f)
            fill(model)
            let input = model.draft
            f.files.failWrite("movieNights.json", readBack: true)
            await model.save()
            let command = try #require(model.submission)
            if case .storageFailure? = model.outcome {} else { Issue.record("Read-back muss als Speicherfehler sichtbar sein.") }
            #expect(model.draft == input && model.needsStorageRetry && !model.canEdit)
            #expect(model.takePublishedPoll() == nil)
            model.changeDates()
            #expect(model.isReviewing)
            model.edit { $0.invitation.title = "Darf den unklaren Auftrag nicht ändern" }
            #expect(model.draft == input)
            await model.save()
            #expect(model.isComplete && model.submission == command)
            let poll = try #require(model.takePublishedPoll())
            #expect(poll.id == model.pollID && poll.resultEventID == model.resultEventID)
            let saved = try await f.local.loadConfirmed()
            #expect(saved.pollRecords.count == 1 && saved.pollRecords.first?.command == command)
            #expect(saved.pollsByGroup[f.group]?.count == 1)
        }
    }

    @Test func doubleTapDuringAdmissionAndActivationRoundTripCannotCreateAnotherPoll() async throws {
        try await withPlanningFixture { f in
            let model = createModel(f)
            fill(model)
            let gate = SnapshotBuildTestGate()
            f.control.accessGate = gate
            let save = Task { await model.save() }
            try await dataSafetyEventually("Formular wartet an der Zulassung.") { gate.isHolding }
            #expect(model.isSaving && !model.canSave && !model.canEdit)
            await model.save()
            f.activate("completion-other")
            f.activate(f.group)
            gate.release()
            await save.value
            #expect(!model.isCurrent && model.hasChanges && model.takePublishedPoll() == nil)
            let saved = try await f.local.loadConfirmed()
            let hasNoPolls = saved.pollsByGroup[f.group]?.isEmpty ?? true
            #expect(saved.pollRecords.isEmpty && hasNoPolls)
        }
    }

    @Test func informationConflictRetainsTypedTextUntilExplicitLatestBaselineReview() async throws {
        try await withPlanningFixture { f in
            let poll = try await seedPoll(f)
            let model = infoModel(poll, f)
            #expect(!model.canSave && !model.hasChanges)
            model.setInvitationEditing(true)
            let appliedByModel = model.applyInvitation(.init(title: "Mein noch ungespeicherter Titel", note: model.note))
            #expect(appliedByModel)
            model.setInvitationEditing(false)
            let remote = try MovieNightPollCommand.updateInformation(baseline: poll,
                title: "Neuer Titel vom zweiten Gerät", note: "Neue Notiz", now: PollTestSupport.now)
            let result = await f.nights.performPoll(remote, authority: f.planningAuthority())
            #expect(result == .confirmed(remote.id))
            #expect(model.requiresReview && !model.canSave && model.title == "Mein noch ungespeicherter Titel")
            #expect(model.latest?.title == "Neuer Titel vom zweiten Gerät")
            model.reviewLatest()
            #expect(!model.requiresReview && model.canSave && model.title == "Mein noch ungespeicherter Titel")
            await model.save()
            #expect(model.isComplete)
            let saved = try await f.local.loadConfirmed()
            #expect(saved.pollsByGroup[f.group]?.first?.title == "Mein noch ungespeicherter Titel")
            #expect(saved.pollsByGroup[f.group]?.first?.payload == poll.payload)
        }
    }

    @Test func foreignMemberCannotEditInformationAndCreatorCancellationKeepsOptionsAndHistory() async throws {
        try await withPlanningFixture { f in
            let poll = try await seedPoll(f)
            f.users.selectedUser = f.namesake
            let foreign = infoModel(poll, f)
            #expect(!foreign.canEdit && !foreign.canCancel && !foreign.canSave)
            foreign.setInvitationEditing(true)
            let appliedByForeign = foreign.applyInvitation(.init(title: "Fremde Änderung", note: foreign.note))
            #expect(!appliedByForeign)
            foreign.setInvitationEditing(false)
            await foreign.save(cancel: true)
            #expect(foreign.title == poll.title && foreign.submission == nil)
            f.users.selectedUser = f.member
            let creator = infoModel(poll, f)
            creator.setInvitationEditing(true)
            let appliedByCreator = creator.applyInvitation(.init(title: creator.title, note: "Nicht unbemerkt mit dem Abbruch speichern"))
            #expect(appliedByCreator)
            creator.setInvitationEditing(false)
            #expect(creator.canCancel)
            await creator.save(cancel: true)
            #expect(creator.isComplete)
            let saved = try await f.local.loadConfirmed()
            let cancelled = try #require(saved.pollsByGroup[f.group]?.first)
            let status = try cancelled.status()
            #expect(status == .cancelled && cancelled.payload == poll.payload && cancelled.note == poll.note)
            #expect(saved.eventsByGroup[f.group] == [f.event])
            #expect(f.movies.movies == [f.watched] && f.movies.backlogMovies == [f.backlog])
        }
    }

    @Test func offlineCreationShowsDurablePendingAndSurvivesRestart() async throws {
        let f = try CompletionWorkflowFixture(cloudQueues: true)
        do {
            try await f.seed()
            let model = createModel(f)
            fill(model)
            await model.save()
            if case .acceptedPendingSync? = model.outcome {} else { Issue.record("Offlineannahme braucht einen sichtbaren Pendingbeleg.") }
            #expect(model.isComplete && model.message?.contains("Lokal gespeichert") == true)
            let command = try #require(model.submission)
            let published = try #require(model.takePublishedPoll())
            #expect(published.id == model.pollID && published.resultEventID == model.resultEventID)
            #expect(model.takePublishedPoll() == nil)
            let status = f.nights.pollPublicationSyncMessage(groupID: f.group, pollID: published.id)
            #expect(status?.contains("ausstehend") == true)
            #expect(f.nights.pollSyncMessage(groupID: f.group, pollID: published.id, memberID: f.member.id) == nil)
            await f.restart()
            let saved = try await f.local.loadConfirmed()
            #expect(saved.pollRecords.count == 1 && saved.pollRecords.first?.command == command)
            #expect(saved.pollRecords.first?.cloudPending == true)
            #expect(f.nights.pollsByGroup[f.group]?.first?.id == model.pollID)
            await f.cleanup()
        } catch {
            await f.cleanup()
            throw error
        }
    }

    @Test func confirmedPermissionDenialPreservesInputAndDisablesFurtherEditingUntilReopen() async throws {
        try await withPlanningFixture { f in
            let model = MovieNightPollCreateModel(authority: f.planningAuthority(), nights: f.nights,
                makeAuthority: { f.planningAuthority() }, planningTimeZoneID: "Europe/Berlin",
                now: { PollTestSupport.now }, perform: { _, _ in .permissionDenied })
            fill(model)
            let input = model.draft
            await model.save()
            #expect(model.outcome == .permissionDenied && model.permissionWasDenied)
            #expect(!model.canSave && !model.canEdit && model.draft == input)
            #expect(model.protectsDismissal && !model.isComplete)
            let saved = try await f.local.loadConfirmed()
            #expect(saved.pollRecords.isEmpty)
        }
    }

    private func createModel(_ f: CompletionWorkflowFixture) -> MovieNightPollCreateModel {
        MovieNightPollCreateModel(authority: f.planningAuthority(), nights: f.nights,
            makeAuthority: { f.planningAuthority() }, planningTimeZoneID: "Europe/Berlin",
            now: { PollTestSupport.now }, perform: { command, authority in
                await f.nights.performPoll(command, authority: authority, now: PollTestSupport.now)
            })
    }

    private func fill(_ model: MovieNightPollCreateModel) {
        model.edit { $0.invitation.title = "Unser nächster Filmabend" }
        model.tap(.init(year: 2099, month: 6, day: 1))
        guard let id = model.draft.options.first?.id else {
            Issue.record("Der erste Kalendertermin fehlt.")
            return
        }
        model.openTime(id)
        model.updateTime(.init(hour: 19, minute: 30))
        model.commitTime()
        model.tap(.init(year: 2099, month: 6, day: 2))
        model.beginReview()
    }

    private func seedPoll(_ f: CompletionWorkflowFixture) async throws -> MovieNightPoll {
        let create = try MovieNightPollCommand.createDatePoll(groupID: f.group, creatorID: f.member.id,
            title: "Gemeinsamer Abend", options: [.init(utcMinute: 30_000_060), .init(utcMinute: 30_000_120)],
            planningTimeZoneID: "Europe/Berlin", now: PollTestSupport.now)
        let result = await f.nights.performPoll(create, authority: f.planningAuthority(), now: PollTestSupport.now)
        #expect(result == .confirmed(create.id))
        return try #require(f.nights.pollsByGroup[f.group]?.first)
    }

    private func infoModel(_ poll: MovieNightPoll, _ f: CompletionWorkflowFixture) -> MovieNightPollInfoModel {
        MovieNightPollInfoModel(poll: poll, authority: f.planningAuthority(), nights: f.nights,
            makeAuthority: { f.planningAuthority() }, now: { PollTestSupport.now }, perform: { command, authority in
                await f.nights.performPoll(command, authority: authority, now: PollTestSupport.now)
            })
    }
}
