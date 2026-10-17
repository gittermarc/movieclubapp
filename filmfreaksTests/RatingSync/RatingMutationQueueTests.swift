import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct RatingMutationQueueTests {
    @Test func latestIntentWinsForEveryOperationTransition() throws {
        let first = try RatingJournalTestFixtures.upsert()
        let replacement = try RatingJournalTestFixtures.upsert(
            movieId: first.key.movieId, reviewerId: first.key.reviewerId, comment: "Neu"
        )
        let deletion = RatingJournalTestFixtures.delete(for: first)
        let nextDeletion = RatingJournalTestFixtures.delete(for: first)
        let cases: [(RatingCloudMutation, RatingCloudMutation)] = [
            (first, replacement), (first, deletion), (deletion, replacement), (deletion, nextDeletion)
        ]

        for (old, new) in cases {
            var queue = RatingMutationQueue()
            queue.put(RatingJournalEntry(mutation: old))
            queue.put(RatingJournalEntry(mutation: new))
            #expect(queue.contains(new))
            #expect(!queue.contains(old))
            let removedOld = queue.remove(old)
            #expect(!removedOld)
            let retained = queue.entries(groupId: "group-a").map(\.mutation)
            #expect(retained == [new])
            let removedNew = queue.remove(new)
            #expect(removedNew)
            #expect(queue.entries(groupId: "group-a").isEmpty)
        }
    }

    @Test func restoringOneGroupPreservesOthersAndDefaultContext() throws {
        let groupA = try RatingJournalTestFixtures.upsert()
        let groupB = try RatingJournalTestFixtures.upsert(groupId: "group-b")
        let defaultGroup = try RatingJournalTestFixtures.upsert(groupId: nil)
        let replacement = try RatingJournalTestFixtures.upsert()
        var queue = RatingMutationQueue()
        for mutation in [groupA, groupB, defaultGroup] { queue.put(RatingJournalEntry(mutation: mutation)) }

        queue.restore([RatingJournalEntry(mutation: replacement)], groupId: " group-a ")

        let restored = queue.entries(groupId: "group-a").map(\.mutation)
        let untouched = queue.entries(groupId: "group-b").map(\.mutation)
        let local = queue.entries(groupId: " \n ").map(\.mutation)
        #expect(restored == [replacement])
        #expect(untouched == [groupB])
        #expect(local == [defaultGroup])
    }

    @Test func readyExcludesBlockedFutureAndInFlightMutations() throws {
        let ready = try RatingJournalTestFixtures.upsert()
        let future = try RatingJournalTestFixtures.upsert()
        let blocked = try RatingJournalTestFixtures.upsert()
        let inFlight = try RatingJournalTestFixtures.upsert()
        let now = RatingJournalTestFixtures.date
        var queue = RatingMutationQueue()
        queue.put(RatingJournalEntry(mutation: ready))
        queue.put(RatingJournalEntry(mutation: future, nextAttemptAt: now.addingTimeInterval(5)))
        queue.put(RatingJournalEntry(mutation: blocked, block: .permanentFailure))
        queue.put(RatingJournalEntry(mutation: inFlight))

        let initial = queue.ready(at: now, excluding: [inFlight.key]).map(\.mutation)
        let afterDeadline = queue.ready(at: now.addingTimeInterval(5), excluding: [inFlight.key]).map(\.mutation)
        #expect(initial == [ready])
        #expect(Set(afterDeadline.map(\.id)) == [ready.id, future.id])
    }

    @Test func sameMovieAndNameDoNotMergeDifferentReviewersOrGroups() throws {
        let movie = UUID()
        let reviewer = UUID()
        let first = try RatingJournalTestFixtures.upsert(movieId: movie, reviewerId: reviewer)
        let second = try RatingJournalTestFixtures.upsert(movieId: movie)
        let otherGroup = try RatingJournalTestFixtures.upsert(groupId: "group-b", movieId: movie, reviewerId: reviewer)
        var queue = RatingMutationQueue()
        for mutation in [first, second, otherGroup] { queue.put(RatingJournalEntry(mutation: mutation)) }

        #expect(queue.entries(groupId: "group-a").count == 2)
        #expect(queue.entries(groupId: "group-b").count == 1)
        #expect(queue.contains(first))
        #expect(queue.contains(second))
        #expect(queue.contains(otherGroup))
    }
}
