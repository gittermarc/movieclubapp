import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct AppPushInboxTests {
    @Test func splashAndQuickstartRetainPushUntilReady() throws {
        let inbox = AppPushInbox()
        let window = UUID()
        let request = try #require(inbox.enqueue(groupID: "  group-a  ", kind: "rating"))
        #expect(inbox.claim(windowID: window, isReady: false) == nil)
        #expect(inbox.claim(windowID: window, isReady: false) == nil)
        #expect(inbox.pendingCount == 1)
        #expect(inbox.claim(windowID: window, isReady: true) == request)
        #expect(request.groupID == "group-a")
        inbox.complete(requestID: request.id, windowID: window)
        #expect(inbox.pendingCount == 0)
        #expect(inbox.claim(windowID: window, isReady: true) == nil)
    }

    @Test func twoWindowsCannotOpenOnePushAndStaleCompletionCannotConsumeTheNext() throws {
        let inbox = AppPushInbox()
        let firstWindow = UUID()
        let secondWindow = UUID()
        let first = try #require(inbox.enqueue(groupID: "a"))
        let second = try #require(inbox.enqueue(groupID: "b"))
        #expect(inbox.claim(windowID: firstWindow, isReady: true) == first)
        #expect(inbox.claim(windowID: secondWindow, isReady: true) == nil)
        inbox.complete(requestID: first.id, windowID: secondWindow)
        #expect(inbox.pendingCount == 2)
        inbox.complete(requestID: first.id, windowID: firstWindow)
        #expect(inbox.claim(windowID: secondWindow, isReady: true) == second)
        inbox.complete(requestID: first.id, windowID: firstWindow)
        #expect(inbox.pendingCount == 1)
        inbox.complete(requestID: second.id, windowID: secondWindow)
        #expect(inbox.pendingCount == 0)
    }

    @Test func closingAWindowReturnsOnlyItsUnprocessedClaimInOriginalOrder() throws {
        let inbox = AppPushInbox()
        let closing = UUID()
        let remaining = UUID()
        let first = try #require(inbox.enqueue(groupID: "a"))
        let second = try #require(inbox.enqueue(groupID: "b"))
        #expect(inbox.claim(windowID: closing, isReady: true) == first)
        inbox.release(windowID: remaining)
        #expect(inbox.claim(windowID: remaining, isReady: true) == nil)
        inbox.release(windowID: closing)
        #expect(inbox.claim(windowID: remaining, isReady: true) == first)
        inbox.complete(requestID: first.id, windowID: remaining)
        #expect(inbox.claim(windowID: remaining, isReady: true) == second)
    }

    @Test func blankGroupDoesNotCreateWork() {
        let inbox = AppPushInbox()
        #expect(inbox.enqueue(groupID: " \n ") == nil)
        #expect(inbox.pendingCount == 0)
        #expect(inbox.revision == 0)
    }

    @Test func stayingInADraftPausesTheRetainedPushAcrossAllWindowsUntilExplicitResume() throws {
        let inbox = AppPushInbox()
        let firstWindow = UUID()
        let secondWindow = UUID()
        let request = try #require(inbox.enqueue(groupID: "a"))
        #expect(inbox.claim(windowID: firstWindow, isReady: true) == request)

        inbox.release(windowID: firstWindow, pauseDelivery: true)

        #expect(inbox.deliveryPaused)
        #expect(inbox.pendingCount == 1)
        #expect(inbox.claim(windowID: secondWindow, isReady: true) == nil)
        inbox.release(windowID: firstWindow)
        #expect(inbox.deliveryPaused)
        inbox.resumeDelivery()
        #expect(!inbox.deliveryPaused)
        #expect(inbox.claim(windowID: secondWindow, isReady: true) == request)
    }
}
