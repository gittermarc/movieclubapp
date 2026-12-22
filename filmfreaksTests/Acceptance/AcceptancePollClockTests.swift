import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct AcceptancePollClockTests {
    @Test func defaultCreationAndFinalizationUseTheSameInjectedClockAtTheStoreBoundary() async throws {
        let f = try AcceptanceJourneyFixture()
        do {
            await f.ready()
            // Historical wall dates make an accidental Date() at the store
            // boundary reject this otherwise valid, explicitly injected future.
            f.now = Date(timeIntervalSince1970: 0)
            let create = makeCreation(f)
            #expect(create.canSave)
            await create.save()
            #expect(create.isComplete)
            let poll = try f.poll(create.pollID)
            #expect(poll.createdAt == f.now && poll.updatedAt == f.now)
            let content = try poll.dateContent()
            #expect(content.planningTimeZoneID == "UTC")
            #expect(content.options.map(\.utcMinute) == [2_640, 4_080])
            let option = try #require(content.options.first)
            let model = MovieNightPollFinalizationModel(poll: poll, authority: f.authority(),
                movies: f.movies, nights: f.nights, users: f.users,
                makeAuthority: { f.authority() }, now: { f.now })
            model.select(option.id)
            #expect(model.canConfirm)
            #expect(model.prepareConfirmation())
            let operation = try #require(model.submission?.operationID)
            await model.save()
            #expect(model.outcome == .confirmed(operation))
            let disk = try await f.local.loadConfirmed()
            #expect(disk.pollFinalizations.count == 1)
            #expect(disk.pollFinalizations.first?.id == operation)
            let event = try #require(disk.eventsByGroup[f.group]?.first)
            #expect(event.id == poll.resultEventID)
            #expect(event.proposedStart == option.startDate)
            #expect(event.createdAt == f.now)
            await f.restart()
            #expect(try f.event(event.id) == event)
            #expect(try f.poll(poll.id).createdAt == Date(timeIntervalSince1970: 0))
            let reopened = try f.poll(poll.id).dateContent()
            #expect(reopened == content)
            await f.cleanup()
        } catch {
            await f.cleanup()
            throw error
        }
    }

    @Test func anUnconfirmedChoiceExpiresAtTheInjectedBoundaryWithoutCreatingAnIntent() async throws {
        let f = try AcceptanceJourneyFixture()
        do {
            await f.ready()
            f.now = Date(timeIntervalSince1970: 0)
            let create = makeCreation(f)
            await create.save()
            let poll = try f.poll(create.pollID)
            let option = try #require(poll.dateContent().options.first)
            let model = MovieNightPollFinalizationModel(poll: poll, authority: f.authority(),
                movies: f.movies, nights: f.nights, users: f.users,
                makeAuthority: { f.authority() }, now: { f.now })
            model.select(option.id)
            #expect(model.canConfirm)
            f.now = option.startDate
            #expect(!model.canConfirm)
            #expect(!model.prepareConfirmation())
            await model.save()
            let disk = try await f.local.loadConfirmed()
            #expect(disk.pollFinalizations.isEmpty)
            #expect(disk.eventsByGroup[f.group]?.isEmpty ?? true)
            #expect(model.submission == nil)
            #expect(try f.poll(poll.id).status() == .open)
            await f.cleanup()
        } catch {
            await f.cleanup()
            throw error
        }
    }

    @Test func berlinGapCannotPublishAndBothAutumnInstantsSurviveRestart() async throws {
        let f = try AcceptanceJourneyFixture()
        do {
            await f.ready()
            f.now = Date(timeIntervalSince1970: 1_800_000_000)
            let create = MovieNightPollCreateModel(authority: f.authority(), nights: f.nights,
                makeAuthority: { f.authority() }, now: { f.now })
            #expect(!create.hasChanges && !create.protectsDismissal)
            create.edit {
                $0.title = "Zeitumstellung"
                $0.options[0].dateText = "28.03.2027"
                $0.options[0].timeText = "02:30"
                $0.options[1].dateText = "31.10.2027"
                $0.options[1].timeText = "02:30"
                $0.options[1].occurrence = .last
            }
            #expect(!create.canSave)
            await create.save()
            let before = try await f.local.loadConfirmed()
            #expect(before.pollRecords.isEmpty && create.submission == nil)
            create.edit { $0.options[0].dateText = "31.10.2027" }
            #expect(!create.canSave)
            create.edit { $0.options[0].occurrence = .first }
            let ids = create.draft.options.map(\.id)
            try #require(create.canSave)
            await create.save()
            try #require(create.isComplete)
            let published = try f.poll(create.pollID)
            let content = try published.dateContent()
            #expect(content.planningTimeZoneID == "Europe/Berlin")
            #expect(content.options.map(\.id) == ids)
            // 00:30 and 01:30 UTC, independently of the simulator's time zone.
            #expect(content.options.map(\.utcMinute) == [30_415_710, 30_415_770])
            await f.restart()
            let restored = try f.poll(create.pollID)
            #expect(restored == published)
            let disk = try await f.local.loadConfirmed()
            #expect(disk.pollRecords.count == 1)
            #expect(disk.eventsByGroup[f.group]?.isEmpty ?? true)
            await f.cleanup()
        } catch {
            await f.cleanup()
            throw error
        }
    }

    @Test func publicationRechecksTheInjectedClockAfterTheLastEdit() async throws {
        let f = try AcceptanceJourneyFixture()
        do {
            await f.ready()
            let boundary = Date(timeIntervalSince1970: 158_400) // 02.01.1970 20:00 UTC
            f.now = boundary.addingTimeInterval(-1)
            let create = makeCreation(f)
            let draft = create.draft
            try #require(create.canSave)
            f.now = boundary.addingTimeInterval(1)
            await create.save()
            #expect(!create.isComplete && create.submission == nil)
            #expect(create.canEdit && create.protectsDismissal && create.draft == draft)
            #expect(create.validationMessage?.contains("Zukunft") == true)
            let before = try await f.local.loadConfirmed()
            #expect(before.pollRecords.isEmpty)
            #expect(before.pollsByGroup[f.group]?.isEmpty ?? true)
            create.edit { $0.options[0].timeText = "20:01" }
            try #require(create.canSave)
            await create.save()
            let content = try f.poll(create.pollID).dateContent()
            #expect(content.planningTimeZoneID == "UTC")
            #expect(content.options.map(\.utcMinute) == [2_641, 4_080])
            #expect(content.options.map(\.id) == draft.options.map(\.id))
            await f.cleanup()
        } catch {
            await f.cleanup()
            throw error
        }
    }

    private func makeCreation(_ f: AcceptanceJourneyFixture) -> MovieNightPollCreateModel {
        let model = MovieNightPollCreateModel(authority: f.authority(), nights: f.nights,
            makeAuthority: { f.authority() }, planningTimeZoneID: "UTC", now: { f.now })
        model.edit {
            $0.title = "Die injizierte Uhr gilt bis zum bestätigten Write"
            $0.options[0].dateText = "02.01.1970"
            $0.options[0].timeText = "20:00"
            $0.options[1].dateText = "03.01.1970"
            $0.options[1].timeText = "20:00"
        }
        return model
    }
}
