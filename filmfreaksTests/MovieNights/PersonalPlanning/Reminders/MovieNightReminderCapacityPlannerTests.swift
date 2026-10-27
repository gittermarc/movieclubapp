import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightReminderCapacityPlannerTests {
    private typealias Support = MovieNightReminderPlannerTestSupport

    @Test func earliestFirstWithStableTiesAndForeignRequestsReducingTheAppBudget() throws {
        var choices: [MovieNightReminderChoice] = []
        var sources: [MovieNightReminderKey: MovieNightReminderSource] = [:]
        for index in 0..<40 {
            let id = try #require(UUID(uuidString: "00000000-0000-0000-0000-\(String(format: "%012d", index + 1))"))
            let event = try Support.established(Support.event(
                start: Support.now.addingTimeInterval(100_000 + Double(index / 5) * 100), id: id))
            let choice = Support.choice(event)
            choices.append(choice)
            sources[choice.key] = Support.source(event)
        }
        let planner = MovieNightReminderPlanner(now: Support.now)
        let plan = try planner.plan(choices: Array(choices.reversed()), sources: sources)
        #expect(plan.requests.count == 32)
        #expect(plan.choices.count == 40)
        #expect(plan.outcomes.filter(\.deferredByCapacity).count == 8)
        #expect(plan.requests.map { $0.payload.key } == Array(choices.prefix(32)).map(\.key))
        let again = try planner.plan(choices: Array(plan.choices.reversed()), sources: sources)
        #expect(again == plan)
        let foreign = try planner.plan(choices: plan.choices, sources: sources, nonOwnedPendingCount: 7)
        #expect(foreign.requests.count == 25)
        #expect(foreign.outcomes.filter(\.deferredByCapacity).count == 15)
        #expect(foreign.choices == plan.choices)
        let full = try planner.plan(choices: plan.choices, sources: sources, nonOwnedPendingCount: Int.max)
        #expect(full.requests.isEmpty)
        let allOutcomesAreDeferred = full.outcomes.allSatisfy { $0.deferredByCapacity }
        #expect(allOutcomesAreDeferred)
        let resumed = try planner.plan(choices: full.choices, sources: sources, nonOwnedPendingCount: 0)
        #expect(resumed.requests == plan.requests)
        #expect(resumed.choices == plan.choices)
    }

    @Test func sameNamesAcrossGroupsAndProfilesRemainDistinctRecipients() throws {
        let sharedEventID = UUID()
        let first = try Support.established(Support.event(group: "group-one", id: sharedEventID))
        let second = try Support.established(Support.event(group: "group-two", id: sharedEventID))
        let a = Support.choice(first)
        let b = Support.choice(first, memberID: Support.other)
        let c = Support.choice(second)
        let members: Set<UUID> = [Support.member, Support.other]
        let sources: [MovieNightReminderKey: MovieNightReminderSource] = [
            a.key: Support.source(first, members: members),
            b.key: Support.source(first, members: members),
            c.key: Support.source(second, members: members)
        ]
        let plan = try MovieNightReminderPlanner(now: Support.now).plan(choices: [a, b, c], sources: sources)
        #expect(plan.requests.count == 3)
        #expect(Set(plan.requests.map(\.id)).count == 3)
        #expect(Set(plan.requests.map { $0.payload.key }) == Set([a.key, b.key, c.key]))
        #expect(Set(plan.requests.map { $0.message.memberName }) == ["Alex"])
        #expect(Set(plan.requests.map(\.body)).count == 3)
        let choiceByKey = Dictionary(uniqueKeysWithValues: plan.choices.map { ($0.key, $0) })
        for request in plan.requests {
            #expect(request.recipientLabel.contains(request.payload.recipientID.uuidString))
            #expect(request.body.contains(request.payload.recipientID.uuidString))
            #expect(request.body.contains(request.payload.groupID))
            #expect(request.recipientLabel == choiceByKey[request.payload.key]?.recipientLabel)
        }
        #expect(a.recipientLabel != b.recipientLabel)
        // Removing the active UI context from inputs cannot transfer a wish.
        let otherContextOnly = try MovieNightReminderPlanner(now: Support.now)
            .plan(choices: plan.choices, sources: [b.key: sources[b.key]!])
        #expect(otherContextOnly.requests.map { $0.payload.key } == [b.key])
        #expect(otherContextOnly.choices.count == 3)
        #expect(otherContextOnly.choices.allSatisfy { $0.endReason == nil })
    }

    @Test func sourceProjectionNeverTreatsMissingCachedDataAsConfirmedRemoval() throws {
        let event = Support.event()
        let choice = Support.choice(event)
        func project(events: [MovieNightEvent], members: Set<UUID>? = [Support.member],
                     read: MovieNightReminderSourceRead = .complete,
                     removed: Bool = false) -> MovieNightReminderSource {
            MovieNightReminderSource.project(key: choice.key, events: events, responses: [],
                memberIDs: members, groupName: "Club", memberName: "Alex", read: read,
                confirmedRemoval: removed)
        }
        #expect(project(events: []) == .unresolved(.missingFacts))
        #expect(project(events: [event], members: nil) == .unresolved(.missingFacts))
        #expect(project(events: [], read: .partial) == .unresolved(.partial))
        #expect(project(events: [event, event]) == .unresolved(.ambiguousSource))
        #expect(project(events: [], removed: true) == .removed)
        #expect(project(events: [event], members: []) == .membershipLost)
        #expect(project(events: [event], members: [], read: .temporary) == .unresolved(.temporary))
        let absent = try MovieNightReminderPlanner(now: Support.now).plan(choices: [choice], sources: [:])
        #expect(absent.outcomes.first?.state == .notLoaded)
        #expect(absent.choices.first?.endReason == nil)
    }

    @Test func invalidChoicesAndExhaustedGenerationsCannotProduceRequests() throws {
        let event = try Support.established(Support.event())
        var choice = Support.choice(event)
        choice.generation = 0
        #expect(throws: MovieNightReminderValueError.invalid) {
            try Support.plan(choice, source: Support.source(event))
        }
        choice.generation = UInt64.max
        #expect(throws: MovieNightReminderValueError.generationExhausted) {
            try Support.plan(choice, source: Support.source(event))
        }
        choice.generation = 1
        #expect(throws: MovieNightReminderValueError.invalid) {
            try MovieNightReminderPlanner(now: Support.now).plan(choices: [choice, choice], sources: [:])
        }
        #expect(throws: MovieNightReminderValueError.invalid) {
            try MovieNightReminderPlanner(now: Date(timeIntervalSince1970: .infinity))
                .plan(choices: [choice], sources: [:])
        }
    }
}
