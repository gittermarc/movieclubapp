import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct RatingCloudSyncCoordinatorConcurrencyTests {
    @Test(arguments: [false, true], [false, true])
    func olderAcknowledgementCannotRemoveNewerUpsertOrDelete(oldDelete: Bool, newDelete: Bool) async throws {
        let fixture = try RatingCoordinatorTestFixture()
        defer { fixture.cleanup() }
        fixture.cloud.hold = true
        let movie = UUID()
        let reviewer = UUID()
        let old: RatingCloudMutation
        if oldDelete {
            old = try fixture.coordinator.queueDelete(movieId: movie, groupId: "group-a", reviewerId: reviewer)
        } else {
            old = try fixture.enqueue(movieId: movie, reviewerId: reviewer)
        }
        let drain = Task { @MainActor in await fixture.coordinator.flushNow() }
        try await ratingCoordinatorEventually { fixture.cloud.sent.count == 1 }
        let new: RatingCloudMutation
        if newDelete {
            new = try fixture.coordinator.queueDelete(movieId: movie, groupId: "group-a", reviewerId: reviewer)
        } else {
            new = try fixture.enqueue(movieId: movie, reviewerId: reviewer, comment: "Neu während Upload")
        }
        let oldOutcome: RatingCloudOutcome = oldDelete ? .deleted : .applied(serverRating: old.rating)
        fixture.cloud.finish(old, with: .success(oldOutcome))
        try await ratingCoordinatorEventually { fixture.cloud.sent.count == 2 }

        let pending = fixture.coordinator.pendingEntries(groupId: "group-a")
        let durable = try fixture.journal.entries(groupId: "group-a")
        let obsoleteCompletion = fixture.state.events.contains {
            if case .completed(let mutation, _, let isCurrent) = $0 { return mutation.id == old.id && !isCurrent }
            return false
        }
        #expect(pending.first?.mutation == new)
        #expect(durable.first?.mutation == new)
        #expect(obsoleteCompletion)
        #expect(fixture.cloud.maximumActive == 1)
        let newOutcome: RatingCloudOutcome = newDelete ? .deleted : .applied(serverRating: new.rating)
        fixture.cloud.finish(new, with: .success(newOutcome))
        await drain.value
        #expect(fixture.coordinator.pendingEntries(groupId: "group-a").isEmpty)
    }

    @Test(arguments: [false, true])
    func obsoleteFailureCannotBlockOrChangeNewerMutation(newDelete: Bool) async throws {
        let fixture = try RatingCoordinatorTestFixture()
        defer { fixture.cleanup() }
        fixture.cloud.hold = true
        let old = try fixture.enqueue()
        let drain = Task { @MainActor in await fixture.coordinator.flushNow() }
        try await ratingCoordinatorEventually { fixture.cloud.sent.count == 1 }
        let new: RatingCloudMutation
        if newDelete {
            new = try fixture.coordinator.queueDelete(
                movieId: old.key.movieId, groupId: old.key.groupId, reviewerId: old.key.reviewerId
            )
        } else {
            new = try fixture.enqueue(movieId: old.key.movieId, reviewerId: old.key.reviewerId, comment: "Neue Absicht")
        }
        fixture.cloud.finish(old, with: .failure(NSError(domain: "ObsoleteUpload", code: 1)))
        try await ratingCoordinatorEventually { fixture.cloud.sent.count == 2 }

        let current = fixture.coordinator.pendingEntries(groupId: "group-a").first
        let oldFailure = fixture.state.events.contains {
            if case .failed(let mutation, _, _, let isCurrent) = $0 { return mutation.id == old.id && !isCurrent }
            return false
        }
        #expect(current?.mutation == new)
        #expect(current?.block == nil)
        #expect(current?.attempts == 1)
        #expect(oldFailure)
        let outcome: RatingCloudOutcome = newDelete ? .deleted : .applied(serverRating: new.rating)
        fixture.cloud.finish(new, with: .success(outcome))
        await drain.value
    }

    @Test func boundedWavesAndOverlappingTriggersNeverDuplicateUploads() async throws {
        let fixture = try RatingCoordinatorTestFixture(maximumConcurrentSends: 2)
        defer { fixture.cleanup() }
        fixture.cloud.hold = true
        for _ in 0..<5 { try fixture.enqueue() }
        let drain = Task { @MainActor in await fixture.coordinator.flushNow() }
        try await ratingCoordinatorEventually { fixture.cloud.sent.count == 2 }
        for _ in 0..<20 { fixture.coordinator.requestFlush() }
        await fixture.coordinator.flushNow()
        #expect(fixture.cloud.sent.count == 2)
        #expect(fixture.cloud.active == 2)

        for mutation in fixture.cloud.sent { fixture.cloud.finish(mutation, with: .success(.applied(serverRating: mutation.rating))) }
        try await ratingCoordinatorEventually { fixture.cloud.sent.count == 4 }
        for mutation in fixture.cloud.sent.suffix(2) { fixture.cloud.finish(mutation, with: .success(.applied(serverRating: mutation.rating))) }
        try await ratingCoordinatorEventually { fixture.cloud.sent.count == 5 }
        let last = try #require(fixture.cloud.sent.last)
        fixture.cloud.finish(last, with: .success(.applied(serverRating: last.rating)))
        await drain.value

        let ids = fixture.cloud.sent.map(\.id)
        #expect(Set(ids).count == 5)
        #expect(fixture.cloud.maximumActive == 2)
        #expect(fixture.coordinator.pendingEntries(groupId: "group-a").isEmpty)
    }
}
