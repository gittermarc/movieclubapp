import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct RatingCloudDirtyJournalTests {
    @Test func upsertsAndDeletesWithRetryStateSurviveRestart() throws {
        let directory = try TemporaryDirectory()
        let journal = RatingCloudDirtyJournal(rootURL: directory.url)
        let upsert = try RatingJournalTestFixtures.upsert()
        let deletion = RatingJournalTestFixtures.delete(for: try RatingJournalTestFixtures.upsert())
        let retry = RatingJournalEntry(
            mutation: upsert, attempts: 2, nextAttemptAt: RatingJournalTestFixtures.date,
            block: .waitingForGroupContext, lastError: "Routing noch nicht verfügbar"
        )
        try journal.upsert(retry)
        try journal.upsert(RatingJournalEntry(mutation: deletion))

        let reloaded = RatingCloudDirtyJournal(rootURL: directory.url)
        let entries = try reloaded.entries(groupId: "group-a")
        #expect(entries.count == 2)
        #expect(entries.contains(retry))
        #expect(entries.contains(RatingJournalEntry(mutation: deletion)))
    }

    @Test func groupsAndReviewersRemainIndependent() throws {
        let directory = try TemporaryDirectory()
        let journal = RatingCloudDirtyJournal(rootURL: directory.url)
        let movieId = UUID()
        let reviewerId = UUID()
        let groupA = try RatingJournalTestFixtures.upsert(movieId: movieId, reviewerId: reviewerId)
        let groupB = try RatingJournalTestFixtures.upsert(groupId: "group-b", movieId: movieId, reviewerId: reviewerId)
        let otherReviewer = try RatingJournalTestFixtures.upsert(movieId: movieId)
        for mutation in [groupA, groupB, otherReviewer] { try journal.upsert(RatingJournalEntry(mutation: mutation)) }

        let entriesA = try journal.entries(groupId: "group-a")
        let entriesB = try journal.entries(groupId: "group-b")
        #expect(Set(entriesA.map { $0.mutation.key.reviewerId }) == [reviewerId, otherReviewer.key.reviewerId])
        #expect(entriesB.map(\.mutation) == [groupB])
    }

    @Test func defaultContextNormalizesWhitespaceAndDoesNotCollideWithNamedDefaultGroup() throws {
        let directory = try TemporaryDirectory()
        let journal = RatingCloudDirtyJournal(rootURL: directory.url)
        let local = try RatingJournalTestFixtures.upsert(groupId: nil)
        let named = try RatingJournalTestFixtures.upsert(groupId: "default")
        try journal.upsert(RatingJournalEntry(mutation: local))
        try journal.upsert(RatingJournalEntry(mutation: named))

        let emptyEntries = try journal.entries(groupId: "")
        let whitespaceEntries = try journal.entries(groupId: " \n ")
        let namedEntries = try journal.entries(groupId: "default")
        #expect(emptyEntries.map(\.mutation) == [local])
        #expect(whitespaceEntries == emptyEntries)
        #expect(namedEntries.map(\.mutation) == [named])
        #expect(journal.journalURL(groupId: nil) != journal.journalURL(groupId: "default"))
    }

    @Test func newestIntentReplacesAllOperationCombinations() throws {
        let directory = try TemporaryDirectory()
        let journal = RatingCloudDirtyJournal(rootURL: directory.url)
        let first = try RatingJournalTestFixtures.upsert()
        let second = try RatingJournalTestFixtures.upsert(
            movieId: first.key.movieId, reviewerId: first.key.reviewerId, comment: "Zweite Fassung"
        )
        let deletion = RatingJournalTestFixtures.delete(for: second)
        let restored = try RatingJournalTestFixtures.upsert(
            movieId: first.key.movieId, reviewerId: first.key.reviewerId, comment: "Wiederhergestellt"
        )
        var previous: RatingCloudMutation?
        for mutation in [first, second, deletion, restored, RatingJournalTestFixtures.delete(for: restored), RatingJournalTestFixtures.delete(for: restored)] {
            try journal.upsert(RatingJournalEntry(mutation: mutation))
            if let previous {
                let removed = try journal.remove(key: previous.key, matchingMutationID: previous.id)
                #expect(removed == false)
            }
            let current = try journal.entries(groupId: "group-a")
            #expect(current.map(\.mutation) == [mutation])
            previous = mutation
        }
    }

    @Test func matchingAcknowledgementAtomicallyPersistsEmptyJournal() throws {
        let directory = try TemporaryDirectory()
        let journal = RatingCloudDirtyJournal(rootURL: directory.url)
        let mutation = try RatingJournalTestFixtures.upsert()
        try journal.upsert(RatingJournalEntry(mutation: mutation))
        let removed = try journal.remove(key: mutation.key, matchingMutationID: mutation.id)
        let reloaded = try RatingCloudDirtyJournal(rootURL: directory.url).entries(groupId: "group-a")

        #expect(removed)
        #expect(reloaded.isEmpty)
        #expect(FileManager.default.fileExists(atPath: journal.journalURL(groupId: "group-a").path))
    }
}
