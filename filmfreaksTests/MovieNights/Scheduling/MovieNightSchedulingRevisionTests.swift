import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightSchedulingRevisionTests {
    @Test func schedulingAndReleaseJoinTheExistingFullCompletionFingerprint() throws {
        let event = CompletionTestData.event(status: .open)
        let established = try MovieNightEventChange(baseline: event, scheduling: .establish)
            .apply(to: event, actorID: event.proposerUserId)
        let released = try MovieNightEventChange(baseline: established,
            scheduling: .release(automaticStatus: .open)).apply(to: established, actorID: event.proposerUserId)
        let unchangedMatch = try MovieNightCompletionEventRevision.matches(established, established)
        let establishedMatch = try MovieNightCompletionEventRevision.matches(event, established)
        let releasedMatch = try MovieNightCompletionEventRevision.matches(established, released)
        #expect(unchangedMatch)
        #expect(!establishedMatch)
        #expect(!releasedMatch)
    }

    @Test func preparedCompletionCannotPassTheDurableBoundaryAfterSchedulingChanged() async throws {
        let resources = DataSafetyResources(component: "scheduling-completion-revision")
        defer { try? resources.dispose() }
        let persistence = MovieNightLocalPersistence(baseDirectory: resources.rootURL)
        let event = CompletionTestData.event(status: .open)
        try await persistence.commitSnapshot(CompletionTestData.snapshot([event]))
        let command = MovieNightEventChange(baseline: event, scheduling: .establish,
            requestedAt: event.createdAt.addingTimeInterval(1))
        let accepted = try await PlanningTestSupport.commit(.change(command), to: persistence, actor: event.proposerUserId)
        let established = try #require(accepted.record?.event)
        let completion = CompletionTestData.completion(for: event)
        await #expect(throws: MovieNightCompletionError.superseded) {
            try await persistence.commitCompletion(completion, expectedEvent: event, permit: .init())
        }
        let afterRejected = try await persistence.loadConfirmed()
        #expect(afterRejected.eventsByGroup[event.groupId] == [established])
        let completed = try await persistence.commitCompletion(completion, expectedEvent: established, permit: .init())
        #expect(completed.schedulingPayload == established.schedulingPayload)
        #expect(completed.completion == completion)
        try await persistence.commitSnapshot(CompletionTestData.snapshot([event]))
        let restarted = MovieNightLocalPersistence(baseDirectory: resources.rootURL)
        let restored = try await restarted.loadConfirmed()
        let actual = try #require(restored.eventsByGroup[event.groupId]?.first)
        #expect(actual.schedulingPayload == established.schedulingPayload)
        #expect(actual.completion == completion)
    }
}
