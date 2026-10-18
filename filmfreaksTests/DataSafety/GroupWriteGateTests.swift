import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct GroupWriteGateTests {
    @Test func foreignGroupPayloadCannotBeAdoptedFromAnotherGroupsJournal() throws {
        let resources = DataSafetyResources(component: "foreign-journal-payload")
        defer { try? resources.dispose() }
        var movie = Movie(title: "Andere Sammlung", year: "2026")
        movie.groupId = "foreign"
        let entry = MovieCloudDirtyJournalEntry(
            movieId: movie.id, operation: .save, token: UUID(), updatedAt: Date(), isBacklog: false, movie: movie
        )
        let url = GroupScopedStorage.movieCloudDirtyJournalURL(root: resources.rootURL, groupId: "selected")
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        let original = try JSONEncoder().encode([entry])
        try original.write(to: url)
        let journal = MovieCloudDirtyJournal(rootURL: resources.rootURL)
        #expect(throws: (any Error).self) { try journal.entriesStrict(groupId: "selected") }
        #expect(try Data(contentsOf: url) == original)
    }

    @Test func blockedMovieGroupDoesNotPreventHealthyGroupFromResuming() async throws {
        let resources = DataSafetyResources(component: "movie-write-gates")
        defer { try? resources.dispose() }
        let state = WriteGateSelection()
        let writer = WriteGateMovieWriter()
        let journal = MovieCloudDirtyJournal(rootURL: resources.rootURL)
        let queue = MovieCloudSyncCoordinator(
            cloudStore: writer, debounce: 600, contextProvider: { state.context },
            beginSync: {}, endSync: {}, networkIsAvailable: { true },
            groupIsWritable: { !state.blocked.contains($0 ?? "default") },
            pendingCountDidChange: { _, _ in }, batchDidSucceed: { _ in },
            batchDidFail: { _, _ in }, dirtyJournal: journal
        )
        defer { queue.pause() }
        let first = UUID()
        let second = UUID()
        queue.queueDelete(movieID: first)
        state.context = MovieRatingWriteContext(groupId: "healthy", activationID: UUID())
        queue.queueDelete(movieID: second)
        state.blocked.insert("blocked")
        queue.pause()
        queue.resume()
        await queue.flushNow()

        #expect(writer.groups == ["healthy"])
        #expect(try journal.entriesStrict(groupId: "blocked").map(\.movieId) == [first])
        #expect(try journal.entriesStrict(groupId: "healthy").isEmpty)
        state.blocked.remove("blocked")
        await queue.flushNow()
        #expect(writer.groups == ["healthy", "blocked"])
    }

    @Test func blockedRatingGroupRetainsJournalWhileHealthyGroupCanSend() async throws {
        let resources = DataSafetyResources(component: "rating-write-gates")
        defer { try? resources.dispose() }
        let state = WriteGateSelection()
        let journal = RatingCloudDirtyJournal(rootURL: resources.rootURL)
        let transport = RatingCoordinatorTestTransport()
        let queue = RatingCloudSyncCoordinator(
            journal: journal, transport: transport, debounce: 600,
            groupIsWritable: { !state.blocked.contains($0 ?? "default") }
        )
        defer { queue.pause() }
        let first = try queue.queueDelete(movieId: UUID(), groupId: "blocked", reviewerId: UUID())
        let second = try queue.queueDelete(movieId: UUID(), groupId: "healthy", reviewerId: UUID())
        state.blocked.insert("blocked")
        queue.pause()
        queue.resume()
        await queue.flushNow()

        #expect(transport.sent.map(\.id) == [second.id])
        #expect(try journal.entries(groupId: "blocked").map { $0.mutation.id } == [first.id])
        state.blocked.remove("blocked")
        await queue.flushNow()
        #expect(transport.sent.map(\.id) == [second.id, first.id])
        #expect(try journal.entries(groupId: "blocked").isEmpty)
    }
}

@MainActor
private final class WriteGateSelection {
    var blocked = Set<String>()
    var context = MovieRatingWriteContext(groupId: "blocked", activationID: UUID())
}

@MainActor
private final class WriteGateMovieWriter: MovieCloudBatchWriting {
    var groups: [String?] = []
    func modifyBatch(saveItems: [(Movie, Bool)], deleteIDs: [UUID], groupIdForDeletes: String?) async throws {
        groups.append(groupIdForDeletes)
    }
}
