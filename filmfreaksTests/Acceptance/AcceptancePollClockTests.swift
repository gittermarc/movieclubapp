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
            let option = try #require(poll.dateContent().options.first)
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
