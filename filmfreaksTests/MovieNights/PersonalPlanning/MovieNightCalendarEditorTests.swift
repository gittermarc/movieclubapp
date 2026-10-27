import Foundation
import EventKitUI
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightCalendarEditorTests {
    @Test func onlyTheNativeSavedActionMeansSaved() {
        #expect(MovieNightCalendarEditorResult(action: .saved) == .saved)
        #expect(MovieNightCalendarEditorResult(action: .canceled) == .cancelled)
        #expect(MovieNightCalendarEditorResult(action: .deleted) == .cancelled)
    }

    @Test func liveFactoryRejectsAnIsolatedRuntimeBeforeOpeningEventKit() throws {
        #expect(!DataSafetyRuntime.allowsLiveServices)
        let event = MovieNightEvent(groupId: "fixture", proposedStart: Date(timeIntervalSince1970: 2_000_000_000),
            proposerUserId: UUID(), proposerName: "Mitglied")
        let source = try MovieNightCalendarSource(event: event, groupName: "Lokale Gruppe")
        var callbacks = 0
        do {
            _ = try MovieNightCalendarEditorFactory.live.make(MovieNightCalendarDraft(source: source), UUID()) { _, _ in callbacks += 1 }
            Issue.record("An isolated runtime must not construct a real calendar editor")
        } catch {
            #expect(error is DataSafetyIsolationError)
        }
        #expect(callbacks == 0)
    }

    @Test func saveIsDeliveredExactlyOnceWithTheOriginalToken() {
        let token = UUID()
        var received: [(UUID, MovieNightCalendarEditorResult)] = []
        let relay = MovieNightCalendarEditorResultRelay(token: token) { received.append(($0, $1)) }

        relay.complete(.saved)
        relay.complete(.cancelled)
        relay.complete(.saved)

        #expect(received.count == 1)
        #expect(received.first?.0 == token)
        #expect(received.first?.1 == .saved)
    }

    @Test func cancelDoesNotBecomeASaveWhenAnOldDelegateReportsAgain() {
        let token = UUID()
        var received: [MovieNightCalendarEditorResult] = []
        let relay = MovieNightCalendarEditorResultRelay(token: token) { _, result in received.append(result) }

        relay.complete(.cancelled)
        relay.complete(.saved)

        #expect(received == [.cancelled])
    }

    @Test func oldAndNewDelegatesKeepSeparateImmutableTokens() {
        let oldToken = UUID()
        let newToken = UUID()
        var received: [UUID] = []
        let old = MovieNightCalendarEditorResultRelay(token: oldToken) { token, _ in received.append(token) }
        let current = MovieNightCalendarEditorResultRelay(token: newToken) { token, _ in received.append(token) }

        old.complete(.saved)
        current.complete(.cancelled)

        #expect(received == [oldToken, newToken])
    }
}
