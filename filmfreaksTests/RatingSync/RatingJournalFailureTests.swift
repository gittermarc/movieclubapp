import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct RatingJournalFailureTests {
    @Test func failedInitialWriteThrowsAndLeavesNoDurableEntry() throws {
        let directory = try TemporaryDirectory()
        let fileSystem = FailingRatingJournalFileSystem()
        fileSystem.failWrites = true
        let journal = RatingCloudDirtyJournal(rootURL: directory.url, fileSystem: fileSystem)
        let entry = RatingJournalEntry(mutation: try RatingJournalTestFixtures.upsert())

        #expect(throws: FailingRatingJournalFileSystem.Failure.self) { try journal.upsert(entry) }
        fileSystem.failWrites = false
        let entries = try journal.entries(groupId: "group-a")
        #expect(entries.isEmpty)
    }

    @Test func failedReplacementAndAcknowledgementRetainPreviousGeneration() throws {
        let directory = try TemporaryDirectory()
        let fileSystem = FailingRatingJournalFileSystem()
        let journal = RatingCloudDirtyJournal(rootURL: directory.url, fileSystem: fileSystem)
        let original = try RatingJournalTestFixtures.upsert()
        let replacement = RatingJournalTestFixtures.delete(for: original)
        try journal.upsert(RatingJournalEntry(mutation: original))
        fileSystem.failWrites = true

        #expect(throws: FailingRatingJournalFileSystem.Failure.self) {
            try journal.upsert(RatingJournalEntry(mutation: replacement))
        }
        #expect(throws: FailingRatingJournalFileSystem.Failure.self) {
            try journal.remove(key: original.key, matchingMutationID: original.id)
        }
        fileSystem.failWrites = false
        let restored = try journal.entries(groupId: "group-a")
        #expect(restored.map(\.mutation) == [original])
    }

    @Test func readAndExistenceFailuresAreNotInterpretedAsEmptyJournals() throws {
        let directory = try TemporaryDirectory()
        let fileSystem = FailingRatingJournalFileSystem()
        let journal = RatingCloudDirtyJournal(rootURL: directory.url, fileSystem: fileSystem)
        let entry = RatingJournalEntry(mutation: try RatingJournalTestFixtures.upsert())
        try journal.upsert(entry)
        fileSystem.failReads = true
        #expect(throws: FailingRatingJournalFileSystem.Failure.self) { try journal.entries(groupId: "group-a") }
        #expect(throws: FailingRatingJournalFileSystem.Failure.self) { try journal.upsert(entry) }
        fileSystem.failReads = false
        fileSystem.failExistence = true
        #expect(throws: FailingRatingJournalFileSystem.Failure.self) { try journal.entries(groupId: "group-a") }
        fileSystem.failExistence = false
        let restored = try journal.entries(groupId: "group-a")
        #expect(restored == [entry])
    }

    @Test func corruptJSONIsRetainedAfterReadAndWriteAttempts() throws {
        let directory = try TemporaryDirectory()
        let journal = RatingCloudDirtyJournal(rootURL: directory.url)
        let url = journal.journalURL(groupId: "group-a")
        let corrupt = Data("{ unterbrochene Datei".utf8)
        try FoundationRatingJournalFileSystem().writeAtomically(corrupt, to: url)
        let entry = RatingJournalEntry(mutation: try RatingJournalTestFixtures.upsert())

        #expect(throws: DecodingError.self) { try journal.entries(groupId: "group-a") }
        #expect(throws: DecodingError.self) { try journal.upsert(entry) }
        #expect(throws: DecodingError.self) {
            try journal.remove(key: entry.mutation.key, matchingMutationID: entry.mutation.id)
        }
        let bytesAfter = try Data(contentsOf: url)
        #expect(bytesAfter == corrupt)
    }

    @Test func unknownVersionIsRetainedWithoutAutomaticReset() throws {
        let directory = try TemporaryDirectory()
        let journal = RatingCloudDirtyJournal(rootURL: directory.url)
        let entry = RatingJournalEntry(mutation: try RatingJournalTestFixtures.upsert())
        let url = journal.journalURL(groupId: "group-a")
        try RatingJournalTestFixtures.writePayload(entries: [entry], groupId: "group-a", version: 27, to: url)
        let before = try Data(contentsOf: url)

        #expect(throws: RatingJournalError.unsupportedVersion(27)) { try journal.entries(groupId: "group-a") }
        #expect(throws: RatingJournalError.unsupportedVersion(27)) { try journal.upsert(entry) }
        let after = try Data(contentsOf: url)
        #expect(after == before)
    }

    @Test func journalRejectsGroupMismatchAndDuplicateKeys() throws {
        let directory = try TemporaryDirectory()
        let journal = RatingCloudDirtyJournal(rootURL: directory.url)
        let entry = RatingJournalEntry(mutation: try RatingJournalTestFixtures.upsert())
        let url = journal.journalURL(groupId: "group-a")
        try RatingJournalTestFixtures.writePayload(entries: [entry], groupId: "group-b", to: url)
        #expect(throws: RatingJournalError.groupMismatch) { try journal.entries(groupId: "group-a") }
        try RatingJournalTestFixtures.writePayload(entries: [entry, entry], groupId: "group-a", to: url)
        #expect(throws: RatingJournalError.duplicateKey) { try journal.entries(groupId: "group-a") }
        let wrongEntry = RatingJournalEntry(mutation: try RatingJournalTestFixtures.upsert(groupId: "group-b"))
        try RatingJournalTestFixtures.writePayload(entries: [wrongEntry], groupId: "group-a", to: url)
        #expect(throws: RatingJournalError.groupMismatch) { try journal.entries(groupId: "group-a") }
    }

    @Test func duplicateMutationIDsAcrossDifferentKeysAreRejected() throws {
        let directory = try TemporaryDirectory()
        let journal = RatingCloudDirtyJournal(rootURL: directory.url)
        let first = try RatingJournalTestFixtures.upsert()
        let second = try RatingJournalTestFixtures.upsert(mutationID: first.id)
        try journal.upsert(RatingJournalEntry(mutation: first))

        #expect(throws: RatingJournalError.mutationIDReused) {
            try journal.upsert(RatingJournalEntry(mutation: second))
        }
        let restored = try journal.entries(groupId: "group-a")
        #expect(restored.map(\.mutation) == [first])
    }

    @Test func duplicateMutationIDInExistingFileIsRejectedOnRestore() throws {
        let directory = try TemporaryDirectory()
        let journal = RatingCloudDirtyJournal(rootURL: directory.url)
        let first = try RatingJournalTestFixtures.upsert()
        let second = try RatingJournalTestFixtures.upsert(mutationID: first.id)
        try RatingJournalTestFixtures.writePayload(
            entries: [RatingJournalEntry(mutation: first), RatingJournalEntry(mutation: second)],
            groupId: "group-a", to: journal.journalURL(groupId: "group-a")
        )

        #expect(throws: RatingJournalError.duplicateMutationID) { try journal.entries(groupId: "group-a") }
    }

    @Test func malformedMutationAndNegativeRetryStateCannotBePersisted() throws {
        let directory = try TemporaryDirectory()
        let journal = RatingCloudDirtyJournal(rootURL: directory.url)
        let valid = try RatingJournalTestFixtures.upsert()
        let invalid = RatingCloudMutation(id: UUID(), key: valid.key, operation: .upsert, rating: nil, createdAt: valid.createdAt)
        #expect(throws: RatingMutationValidationError.missingUpsertPayload) {
            try journal.upsert(RatingJournalEntry(mutation: invalid))
        }
        #expect(throws: RatingJournalError.invalidRetryState) {
            try journal.upsert(RatingJournalEntry(mutation: valid, attempts: -1))
        }
        let current = try journal.entries(groupId: "group-a")
        #expect(current.isEmpty)
    }

    @Test func conflictServerPayloadAndBlockSurviveRestart() throws {
        let directory = try TemporaryDirectory()
        let journal = RatingCloudDirtyJournal(rootURL: directory.url)
        let mutation = try RatingJournalTestFixtures.upsert()
        var remote = try #require(mutation.rating)
        remote.updatedAt = RatingJournalTestFixtures.date.addingTimeInterval(60)
        remote.comment = "Neuerer Serverstand"
        let entry = RatingJournalEntry(mutation: mutation, attempts: 1, block: .conflict, serverRating: remote)
        try journal.upsert(entry)

        let restored = try RatingCloudDirtyJournal(rootURL: directory.url).entries(groupId: "group-a")
        #expect(restored == [entry])
    }

    @Test func conflictPayloadMustBelongToSameStableReviewer() throws {
        let directory = try TemporaryDirectory()
        let journal = RatingCloudDirtyJournal(rootURL: directory.url)
        let mutation = try RatingJournalTestFixtures.upsert()
        var remote = try #require(mutation.rating)
        remote.reviewerId = UUID()

        #expect(throws: RatingJournalError.serverIdentityMismatch) {
            try journal.upsert(RatingJournalEntry(mutation: mutation, block: .conflict, serverRating: remote))
        }
    }
}
