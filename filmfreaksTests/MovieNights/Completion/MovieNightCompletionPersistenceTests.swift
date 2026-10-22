import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightCompletionPersistenceTests {
    @Test func freshFractionalEventTimestampsUseCanonicalPersistedRevision() async throws {
        let resources = DataSafetyResources(component: "completion-fractional-event")
        defer { try? resources.dispose() }
        let persistence = MovieNightLocalPersistence(baseDirectory: resources.rootURL)
        var event = CompletionTestData.event()
        event.createdAt = Date(timeIntervalSinceReferenceDate: 814_123_456.1234567)
        event.updatedAt = event.createdAt
        event.proposedStart = event.createdAt.addingTimeInterval(0.1234567)
        let completion = MovieNightCompletion(eventID: event.id, groupID: event.groupId,
            completedAt: event.createdAt.addingTimeInterval(600.1234567), actorUserID: CompletionTestData.actor,
            watchedDate: event.proposedStart)
        try await persistence.commitSnapshot(CompletionTestData.snapshot([event]))
        let first = try await persistence.commitCompletion(completion, expectedEvent: event, permit: .init())
        let second = try await persistence.commitCompletion(completion, expectedEvent: event, permit: .init())
        #expect(first == second)
        #expect(first.completion == completion)
    }

    @Test func quarantinedCompletionIsLockedWhileAnotherEventCanStillComplete() async throws {
        let resources = DataSafetyResources(component: "completion-quarantine")
        defer { try? resources.dispose() }
        let persistence = MovieNightLocalPersistence(baseDirectory: resources.rootURL)
        var unknown = CompletionTestData.event()
        let raw = "{\"schemaVersion\":88,\"future\":\"original\"}"
        unknown.completionPayload = .init(cloudString: raw)
        let other = CompletionTestData.event()
        try await persistence.commitSnapshot(CompletionTestData.snapshot([unknown, other]))
        await #expect(throws: MovieNightCompletionError.unsupportedVersion) {
            _ = try await persistence.commitCompletion(CompletionTestData.completion(for: unknown),
                expectedEvent: unknown, permit: .init())
        }
        var stale = unknown
        stale.completionPayload = nil
        try await persistence.commitSnapshot(CompletionTestData.snapshot([stale, other]))
        let completion = CompletionTestData.completion(for: other)
        _ = try await persistence.commitCompletion(completion, expectedEvent: other, permit: .init())
        let loaded = try await persistence.loadConfirmed()
        #expect(loaded.eventsByGroup[unknown.groupId]?.count == 2)
        #expect(loaded.eventsByGroup[unknown.groupId]?.first(where: { $0.id == unknown.id })?.completionPayload?.cloudString == raw)
        #expect(loaded.eventsByGroup[other.groupId]?.first(where: { $0.id == other.id })?.completion == completion)
    }

    @Test func orderedSnapshotsCannotEraseCompletionAndRestartKeepsRecoverySeed() async throws {
        let resources = DataSafetyResources(component: "completion-order")
        defer { try? resources.dispose() }
        let persistence = MovieNightLocalPersistence(baseDirectory: resources.rootURL)
        let event = CompletionTestData.event()
        let sibling = CompletionTestData.event()
        let snapshot = CompletionTestData.snapshot([event, sibling])
        try await persistence.commitSnapshot(snapshot)
        let completion = CompletionTestData.completion(for: event)
        let confirmed = try await persistence.commitCompletion(completion, expectedEvent: event, permit: .init())
        // A stale ordinary write and even an omitted event must preserve the fact.
        try await persistence.commitSnapshot(snapshot)
        try await persistence.commitSnapshot(CompletionTestData.snapshot([sibling]))
        let restarted = MovieNightLocalPersistence(baseDirectory: resources.rootURL)
        let loaded = try await restarted.loadConfirmed()
        #expect(loaded.eventsByGroup[event.groupId]?.first(where: { $0.id == event.id }) == confirmed)
        #expect(loaded.eventsByGroup[event.groupId]?.contains(sibling) == true)
        #expect(loaded.pendingCompletionIDs[completion.storageKey] == completion.completionID)
        let repeated = try await restarted.commitCompletion(completion, expectedEvent: event, permit: .init())
        #expect(repeated == confirmed)
        let other = CompletionTestData.completion(for: event)
        await #expect(throws: MovieNightCompletionError.conflict) {
            _ = try await restarted.commitCompletion(other, expectedEvent: event, permit: .init())
        }
        let afterConflict = try await restarted.loadConfirmed()
        #expect(afterConflict.eventsByGroup == loaded.eventsByGroup)
    }

    @Test func failedReadsAndWritesNeverConfirmOrReplaceExistingBytes() async throws {
        let resources = DataSafetyResources(component: "completion-io")
        defer { try? resources.dispose() }
        let files = CompletionFaultFiles()
        let persistence = MovieNightLocalPersistence(baseDirectory: resources.rootURL, fileAccess: files.access)
        let event = CompletionTestData.event()
        try await persistence.commitSnapshot(CompletionTestData.snapshot([event]))
        let url = await persistence.fileURLForTesting()
        let before = files.bytes(url)
        let completion = CompletionTestData.completion(for: event)
        files.setMode(.failReads)
        await #expect(throws: CompletionFaultFiles.Failure.read) { _ = try await persistence.loadConfirmed() }
        await #expect(throws: CompletionFaultFiles.Failure.read) {
            _ = try await persistence.commitCompletion(completion, expectedEvent: event, permit: .init())
        }
        #expect(files.bytes(url) == before)
        files.setMode(.failWrites)
        await #expect(throws: CompletionFaultFiles.Failure.write) {
            _ = try await persistence.commitCompletion(completion, expectedEvent: event, permit: .init())
        }
        #expect(files.bytes(url) == before)
        files.setMode(.normal)
        let loaded = try await persistence.loadConfirmed()
        #expect(loaded.eventsByGroup[event.groupId] == [event])
        #expect(loaded.pendingCompletionIDs.isEmpty)
    }

    @Test func readBackMismatchAndInvalidatedPermitAreExplicitFailures() async throws {
        let resources = DataSafetyResources(component: "completion-verify")
        defer { try? resources.dispose() }
        let files = CompletionFaultFiles()
        let persistence = MovieNightLocalPersistence(baseDirectory: resources.rootURL, fileAccess: files.access)
        let event = CompletionTestData.event()
        let completion = CompletionTestData.completion(for: event)
        try await persistence.commitSnapshot(CompletionTestData.snapshot([event]))
        let url = await persistence.fileURLForTesting()
        let before = files.bytes(url)
        let permit = MovieNightCompletionPermit()
        permit.invalidate()
        await #expect(throws: MovieNightCompletionError.superseded) {
            _ = try await persistence.commitCompletion(completion, expectedEvent: event, permit: permit)
        }
        #expect(files.bytes(url) == before)
        files.setMode(.corruptWrites)
        await #expect(throws: MovieNightCompletionError.persistenceVerification) {
            _ = try await persistence.commitCompletion(completion, expectedEvent: event, permit: .init())
        }
        files.setMode(.normal)
        await #expect(throws: (any Error).self) { _ = try await persistence.loadConfirmed() }
        // A corrupt file is not silently replaced with an empty success.
        await #expect(throws: (any Error).self) { try await persistence.commitSnapshot(.empty()) }
        #expect(files.bytes(url) == Data("corrupt".utf8))
    }

    @Test func staleAcknowledgementCannotRemoveSeedAndMatchingAcknowledgementSurvivesSnapshot() async throws {
        let resources = DataSafetyResources(component: "completion-ack")
        defer { try? resources.dispose() }
        let persistence = MovieNightLocalPersistence(baseDirectory: resources.rootURL)
        let event = CompletionTestData.event()
        let snapshot = CompletionTestData.snapshot([event])
        let completion = CompletionTestData.completion(for: event)
        try await persistence.commitSnapshot(snapshot)
        _ = try await persistence.commitCompletion(completion, expectedEvent: event, permit: .init())
        try await persistence.acknowledgeCompletion(eventID: event.id, groupID: event.groupId, completionID: UUID())
        var loaded = try await persistence.loadConfirmed()
        #expect(loaded.pendingCompletionIDs[completion.storageKey] == completion.completionID)
        try await persistence.acknowledgeCompletion(eventID: event.id, groupID: "other", completionID: completion.completionID)
        loaded = try await persistence.loadConfirmed()
        #expect(loaded.pendingCompletionIDs[completion.storageKey] == completion.completionID)
        try await persistence.acknowledgeCompletion(eventID: event.id, groupID: event.groupId, completionID: completion.completionID)
        try await persistence.commitSnapshot(snapshot)
        loaded = try await persistence.loadConfirmed()
        #expect(loaded.pendingCompletionIDs.isEmpty)
        #expect(loaded.eventsByGroup[event.groupId]?.first?.completion == completion)
    }
}
