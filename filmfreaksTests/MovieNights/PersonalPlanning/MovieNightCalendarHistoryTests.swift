import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightCalendarHistoryTests {
    @Test func confirmedSaveSurvivesNewStoreAndPreservesAdoptedSource() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("calendar-history-\(UUID())")
        defer { try? FileManager.default.removeItem(at: root) }
        let persistence = MovieNightCalendarFileHistoryPersistence(rootURL: root)
        let store = MovieNightCalendarHistoryStore(persistence: persistence)
        let receipt = try record()
        #expect(try store.latest(for: receipt.key) == nil)
        try store.recordSaved(receipt)
        let restarted = MovieNightCalendarHistoryStore(persistence: persistence)
        #expect(try restarted.latest(for: receipt.key) == receipt)
        #expect(try restarted.latest(for: receipt.key)?.source.event.note == "Bring snacks")
        #expect(try restarted.latest(for: receipt.key)?.source.event.suggestedMovie?.title == "Film")
        #expect(store.revision == 1)
    }

    @Test func groupMemberAndEventKeysNeverShareReceipts() throws {
        let persistence = MovieNightCalendarMemoryHistoryPersistence()
        let store = MovieNightCalendarHistoryStore(persistence: persistence)
        let original = try record()
        let otherMember = try record(groupID: original.key.groupID, eventID: original.key.eventID)
        let otherGroup = try record(groupID: "B", memberID: original.key.memberID,
                                    eventID: original.key.eventID)
        let otherEvent = try record(groupID: original.key.groupID, memberID: original.key.memberID)
        for receipt in [original, otherMember, otherGroup, otherEvent] { try store.recordSaved(receipt) }
        let restarted = MovieNightCalendarHistoryStore(persistence: persistence)
        for receipt in [original, otherMember, otherGroup, otherEvent] {
            #expect(try restarted.latest(for: receipt.key) == receipt)
        }
    }

    @Test func repeatedCopyReplacesLatestReceiptButAnOlderCallbackCannotReplaceIt() throws {
        let store = MovieNightCalendarHistoryStore(persistence: MovieNightCalendarMemoryHistoryPersistence())
        let original = try record()
        var updatedEvent = original.source.event
        updatedEvent.note = "New note"
        let latest = MovieNightCalendarHistoryRecord(
            key: original.key,
            source: try MovieNightCalendarSource(event: updatedEvent, groupName: "Club"),
            savedAt: original.savedAt.addingTimeInterval(10)
        )
        try store.recordSaved(original)
        try store.recordSaved(latest)
        try store.recordSaved(original)
        #expect(try store.latest(for: original.key) == latest)
        #expect(store.revision == 2)
    }

    @Test func failedInitialReadNeverOverwritesAnUnknownHistory() throws {
        let persistence = HistoryPersistenceProbe()
        persistence.failLoad = true
        let store = MovieNightCalendarHistoryStore(persistence: persistence)
        let receipt = try record()
        #expect(throws: HistoryPersistenceProbe.Failure.self) { try store.latest(for: receipt.key) }
        #expect(throws: HistoryPersistenceProbe.Failure.self) { try store.recordSaved(receipt) }
        #expect(persistence.writes == 0)
        persistence.failLoad = false
        try store.recordSaved(receipt)
        #expect(try store.latest(for: receipt.key) == receipt)
    }

    @Test func corruptOrFutureHistoryIsPreservedWithoutOverwrite() throws {
        let receipt = try record()
        for data in [Data("invalid".utf8), Data("{\"schemaVersion\":2,\"records\":[]}".utf8)] {
            let persistence = HistoryPersistenceProbe()
            persistence.data = data
            let store = MovieNightCalendarHistoryStore(persistence: persistence)
            #expect(throws: MovieNightCalendarHistoryError.unreadable) {
                try store.recordSaved(receipt)
            }
            #expect(persistence.data == data)
            #expect(persistence.writes == 0)
        }
    }

    @Test func writeFailureDoesNotCreateAConfirmedLocalReceipt() throws {
        let persistence = HistoryPersistenceProbe()
        let store = MovieNightCalendarHistoryStore(persistence: persistence)
        let receipt = try record()
        persistence.failSave = true
        #expect(throws: HistoryPersistenceProbe.Failure.self) { try store.recordSaved(receipt) }
        #expect(try store.latest(for: receipt.key) == nil)
        #expect(persistence.data == nil)
        persistence.failSave = false
        try store.recordSaved(receipt)
        #expect(try store.latest(for: receipt.key) == receipt)
    }

    @Test func readbackMismatchIsAnErrorAndReloadsActualStorage() throws {
        let persistence = HistoryPersistenceProbe()
        persistence.discardSave = true
        let store = MovieNightCalendarHistoryStore(persistence: persistence)
        let receipt = try record()
        #expect(throws: MovieNightCalendarHistoryError.verificationFailed) {
            try store.recordSaved(receipt)
        }
        #expect(try store.latest(for: receipt.key) == nil)
    }

    @Test func saveFollowedByReadbackErrorCanBeRecoveredWithoutInventingRollback() throws {
        let persistence = HistoryPersistenceProbe()
        persistence.failLoadAfterSave = true
        let store = MovieNightCalendarHistoryStore(persistence: persistence)
        let receipt = try record()
        #expect(throws: HistoryPersistenceProbe.Failure.self) { try store.recordSaved(receipt) }
        #expect(persistence.data != nil)
        persistence.failLoad = false
        #expect(try store.latest(for: receipt.key) == receipt)
        let restarted = MovieNightCalendarHistoryStore(persistence: persistence)
        #expect(try restarted.latest(for: receipt.key) == receipt)
    }

    @Test func mismatchedSourceAndInvalidTimestampCannotBecomeReceipts() throws {
        let persistence = HistoryPersistenceProbe()
        let store = MovieNightCalendarHistoryStore(persistence: persistence)
        let receipt = try record()
        let wrongKey = MovieNightCalendarHistoryKey(groupID: "B", memberID: receipt.key.memberID,
                                                   eventID: receipt.key.eventID)
        let mismatched = MovieNightCalendarHistoryRecord(key: wrongKey, source: receipt.source,
                                                        savedAt: receipt.savedAt)
        let nonfinite = MovieNightCalendarHistoryRecord(key: receipt.key, source: receipt.source,
                                                       savedAt: Date(timeIntervalSinceReferenceDate: .infinity))
        for invalid in [mismatched, nonfinite] {
            #expect(throws: MovieNightCalendarHistoryError.unreadable) { try store.recordSaved(invalid) }
        }
        #expect(persistence.writes == 0)
    }

    private func record(groupID: String = "A", memberID: UUID = UUID(),
                        eventID: UUID = UUID()) throws -> MovieNightCalendarHistoryRecord {
        let instant = Date(timeIntervalSince1970: 1_900_000_000)
        let event = MovieNightEvent(
            id: eventID, groupId: groupID, proposedStart: instant.addingTimeInterval(3_600),
            createdAt: instant, updatedAt: instant, proposerUserId: UUID(), proposerName: "Host",
            suggestedMovie: .init(movieId: UUID(), title: "Film", year: "2026", posterPath: nil, tmdbId: nil),
            note: "Bring snacks", status: .scheduled
        )
        return MovieNightCalendarHistoryRecord(
            key: .init(groupID: groupID, memberID: memberID, eventID: eventID),
            source: try MovieNightCalendarSource(event: event, groupName: "Club"), savedAt: instant
        )
    }
}

@MainActor
private final class HistoryPersistenceProbe: MovieNightCalendarHistoryPersistence {
    enum Failure: Error { case injected }
    var data: Data?
    var failLoad = false
    var failSave = false
    var failLoadAfterSave = false
    var discardSave = false
    var writes = 0

    func load() throws -> Data? {
        if failLoad { throw Failure.injected }
        return data
    }

    func save(_ data: Data) throws {
        writes += 1
        if failSave { throw Failure.injected }
        if !discardSave { self.data = data }
        if failLoadAfterSave { failLoad = true }
    }
}
