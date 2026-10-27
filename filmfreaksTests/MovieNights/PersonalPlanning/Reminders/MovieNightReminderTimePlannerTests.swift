import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightReminderTimePlannerTests {
    private typealias Support = MovieNightReminderPlannerTestSupport

    @Test(arguments: [MovieNightReminderLeadTime.thirtyMinutes, .twoHours, .twentyFourHours])
    func everyLeadHasAnExclusiveFutureBoundary(lead: MovieNightReminderLeadTime) throws {
        let duration = try #require(lead.duration)
        let exact = try Support.established(Support.event(start: Support.now.addingTimeInterval(duration)))
        let choice = Support.choice(exact, lead: lead)
        let atBoundary = try Support.plan(choice, source: Support.source(exact))
        #expect(atBoundary.requests.isEmpty)
        #expect(atBoundary.outcomes.first?.state == .leadElapsed)
        let before = try Support.plan(choice, source: Support.source(exact), at: Support.now.addingTimeInterval(-0.001))
        #expect(before.requests.first?.fireDate == Support.now)
        let after = try Support.plan(choice, source: Support.source(exact), at: Support.now.addingTimeInterval(0.001))
        #expect(after.requests.isEmpty)
        #expect(after.outcomes.first?.state == .leadElapsed)
    }

    @Test func elapsedStartAndTriggerNeverCatchUpOnRestart() throws {
        let future = try Support.established(Support.event(start: Support.now.addingTimeInterval(1_799)))
        let initial = try Support.plan(Support.choice(future), source: Support.source(future))
        #expect(initial.outcomes.first?.state == .leadElapsed)
        #expect(initial.requests.isEmpty)
        let atStart = try Support.plan(try #require(initial.choices.first), source: Support.source(future),
            at: future.proposedStart)
        #expect(atStart.outcomes.first?.state == .startPassed)
        let afterRestart = try MovieNightReminderPlanner(now: future.proposedStart.addingTimeInterval(3_600))
            .plan(choices: atStart.choices, sources: [Support.choice(future).key: Support.source(future)])
        #expect(afterRestart.requests.isEmpty)
        #expect(afterRestart.outcomes.first?.state == .startPassed)
    }

    @Test(arguments: ["2026-03-29T18:00:00+02:00", "2026-10-25T18:00:00+01:00"])
    func twentyFourHoursMeansElapsedSecondsAcrossDST(startText: String) throws {
        let start = try #require(ISO8601DateFormatter().date(from: startText))
        let event = try Support.established(Support.event(start: start))
        let plan = try Support.plan(Support.choice(event, lead: .twentyFourHours), source: Support.source(event),
            at: start.addingTimeInterval(-172_800))
        let fire = try #require(plan.requests.first?.fireDate)
        #expect(start.timeIntervalSince(fire) == 86_400)
        let berlin = DateFormatter()
        berlin.locale = Locale(identifier: "en_US_POSIX")
        berlin.timeZone = try #require(TimeZone(identifier: "Europe/Berlin"))
        berlin.dateFormat = "HH:mm"
        let expected = startText.contains("03-29") ? "17:00" : "19:00"
        #expect(berlin.string(from: fire) == expected)
        #expect(berlin.string(from: start) == "18:00")
        // Display zones never feed into elapsed-time arithmetic or identity.
        let newYork = DateFormatter()
        newYork.locale = Locale(identifier: "en_US_POSIX")
        newYork.timeZone = try #require(TimeZone(identifier: "America/New_York"))
        newYork.dateFormat = "HH:mm"
        #expect(newYork.string(from: start) != berlin.string(from: start))
        let again = try Support.plan(try #require(plan.choices.first), source: Support.source(event),
            at: start.addingTimeInterval(-172_800))
        #expect(again.requests == plan.requests)
    }

    @Test func automaticAndManualPlanningUseTheSharedStatus() throws {
        let event = Support.event()
        let choice = Support.choice(event)
        let accepted = try PlanningTestSupport.bound(.accepted, event: event)
        let automatic = try Support.plan(choice, source: Support.source(event, responses: [accepted]))
        #expect(automatic.requests.count == 1)
        var rawScheduled = event
        rawScheduled.status = .scheduled
        let raw = try Support.plan(choice, source: Support.source(rawScheduled))
        #expect(raw.outcomes.first?.state == .proposal)
        let manual = try Support.established(event)
        let openOwn = try Support.plan(choice, source: Support.source(manual,
            members: [Support.member, Support.other]))
        #expect(openOwn.requests.count == 1)
        #expect(openOwn.outcomes.first?.state == .ready)
        #expect(event.status == .open)
        #expect(event.completionPayload == nil)
    }

    @Test func offIsAStoredTerminalChoiceAndUpdatedAtIsNeverATermProof() throws {
        var event = try Support.established(Support.event())
        let initial = try Support.plan(Support.choice(event), source: Support.source(event))
        event.updatedAt = event.updatedAt.addingTimeInterval(12_345)
        let changedMetadata = try Support.plan(try #require(initial.choices.first), source: Support.source(event))
        #expect(changedMetadata == initial)
        var off = try #require(initial.choices.first)
        off.leadTime = .off
        off.endReason = .disabled
        off.evidence = nil
        let disabled = try Support.plan(off, source: Support.source(event))
        #expect(disabled.requests.isEmpty)
        #expect(disabled.outcomes.first?.state == .disabled)
        #expect(disabled.choices == [off])
    }
}
