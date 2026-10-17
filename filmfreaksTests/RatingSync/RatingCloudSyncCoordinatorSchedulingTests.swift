import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct RatingCloudSyncCoordinatorSchedulingTests {
    @Test func repeatedTriggersShareDebounceWithoutPostponingFirstDeadline() async throws {
        let fixture = try RatingCoordinatorTestFixture(debounce: 10)
        defer { fixture.cleanup() }
        try fixture.enqueue()
        try await ratingCoordinatorEventually { fixture.clock.pendingSleepCount == 1 }
        let firstDeadline = fixture.coordinator.scheduledDate
        fixture.clock.advance(by: 4)
        try fixture.enqueue()
        for _ in 0..<20 { fixture.coordinator.requestFlush() }

        #expect(fixture.coordinator.scheduledDate == firstDeadline)
        #expect(fixture.clock.sleepCount == 1)
        #expect(fixture.cloud.sent.isEmpty)
        fixture.clock.advance(by: 6)
        try await ratingCoordinatorEventually {
            fixture.cloud.sent.count == 2 && fixture.coordinator.pendingEntries(groupId: "group-a").isEmpty
        }
        #expect(fixture.coordinator.scheduledDate == nil)
    }

    @Test func offlineChangesRemainDurableAndResumeOnExplicitConnectivityTrigger() async throws {
        let fixture = try RatingCoordinatorTestFixture(debounce: 10)
        defer { fixture.cleanup() }
        fixture.state.online = false
        let mutation = try fixture.enqueue()
        await fixture.coordinator.flushNow()
        fixture.coordinator.requestFlush()

        #expect(fixture.cloud.sent.isEmpty)
        #expect(fixture.coordinator.scheduledDate == nil)
        let durable = try fixture.journal.entries(groupId: "group-a").map(\.mutation)
        #expect(durable == [mutation])
        fixture.state.online = true
        fixture.coordinator.requestFlush()
        try await ratingCoordinatorEventually { fixture.clock.pendingSleepCount == 1 }
        fixture.clock.advance(by: 10)
        try await ratingCoordinatorEventually { fixture.coordinator.pendingEntries(groupId: "group-a").isEmpty }
        #expect(fixture.cloud.sent == [mutation])
    }

    @Test func cancellingScheduledFlushPreventsSendAndAllowsLaterRescheduling() async throws {
        let fixture = try RatingCoordinatorTestFixture(debounce: 10)
        defer { fixture.cleanup() }
        let mutation = try fixture.enqueue()
        try await ratingCoordinatorEventually { fixture.clock.pendingSleepCount == 1 }

        fixture.coordinator.cancelScheduledFlush()
        try await ratingCoordinatorEventually { fixture.clock.pendingSleepCount == 0 }
        fixture.clock.advance(by: 100)
        for _ in 0..<10 { await Task.yield() }
        #expect(fixture.cloud.sent.isEmpty)
        #expect(fixture.coordinator.pendingEntries(groupId: "group-a").count == 1)

        fixture.coordinator.requestFlush()
        try await ratingCoordinatorEventually { fixture.clock.pendingSleepCount == 1 }
        fixture.clock.advance(by: 10)
        try await ratingCoordinatorEventually { fixture.coordinator.pendingEntries(groupId: "group-a").isEmpty }
        #expect(fixture.cloud.sent == [mutation])
    }
}
