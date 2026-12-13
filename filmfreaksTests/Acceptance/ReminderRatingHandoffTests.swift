import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct ReminderRatingHandoffTests {
    @Test func duplicateTapWaitsForLastRevisionAndBothModelWindowsBeforeOpeningOnce() async throws {
        try await withReminderRatingWindow { f, first, drafts, disk in
            let editor = first.session.editor
            let latest = "  Erster Gedanke\nDie letzte Eingabe bleibt erhalten.  "
            editor.editComment("Erster Gedanke")
            let original = try #require(editor.draftRevision)
            let scheduled = f.request
            disk.pauseNextWrite = true
            try f.tap()
            let route = try ReminderPushHandoff(f)
            let dismissal = Task { try await first.dismissals.wait() }
            try await disk.operationGate.whileHeld(operation: dismissal) {
                editor.editComment(latest)
                try f.tap()
                #expect(editor.draftRevision != original)
                #expect(first.handoff.isTransitioning)
                #expect(route.request.personalReminder?.payload == scheduled.payload)
                #expect(f.inbox.pendingCount == 1)
                #expect(f.inbox.claim(windowID: UUID(), isReady: true) == nil)
                let reader = RatingDraftStore(rootURL: f.resources.rootURL)
                let beforeWrite = try await reader.load(key: first.key)
                #expect(beforeWrite == nil)
                #expect(disk.writes == 0 && first.dismissals.value == 0)
                #expect(route.starts == 0 && f.opened.isEmpty)
            }
            #expect(disk.writes == 2)
            try await first.checkFile(latest, in: f)
            #expect(route.starts == 0)

            // A second host joins after the first checkpoint but before its
            // sheet ends. The process registry must discover it on recheck.
            let second = try await ReminderRatingWindow(f, movie: f.secondWatched,
                drafts: drafts, windowID: UUID())
            let other = "Noch ein Entwurf im zweiten Fenster"
            second.session.editor.editComment(other)
            first.session.didDisappear()
            #expect(first.handoff.activeSessionID == first.session.request.id)
            #expect(route.starts == 0)
            first.didDismiss()
            try await second.dismissals.wait()
            try await second.checkFile(other, in: f)
            second.session.didDisappear()
            #expect(route.starts == 0 && f.opened.isEmpty)
            #expect(f.inbox.pendingCount == 1)
            second.didDismiss()
            second.didDismiss()
            try await route.verifySingleOpening(in: f)

            try await f.restart(earlyTap: true)
            let receipts = try f.owner.openingReceipts.snapshot()
            #expect(receipts.count == 1 && receipts.first?.payload == scheduled.payload)
            #expect(f.client.addCount == 1)
            let restored = try await ReminderRatingWindow(f, movie: f.watched,
                drafts: RatingDraftStore(rootURL: f.resources.rootURL), windowID: f.windowID)
            #expect(restored.key == first.key)
            #expect(restored.session.editor.content.comment == latest)
            #expect(restored.session.editor.draftRevision == editor.draftRevision)
            try await second.checkFile(other, in: f)
            #expect(f.inbox.pendingCount == 1 && f.opened.isEmpty)
            let replay = try ReminderPushHandoff(f)
            #expect(replay.request.personalReminder == route.request.personalReminder)
            try await restored.dismissals.wait()
            #expect(replay.starts == 0)
            restored.session.didDisappear()
            restored.didDismiss()
            try await replay.verifySingleOpening(in: f)
            try await restored.checkFile(latest, in: f)
        }
    }

    @Test func failedCheckpointKeepsTheOriginalClaimAndEditorUntilExplicitRetry() async throws {
        try await withReminderRatingWindow { f, window, _, disk in
            let editor = window.session.editor
            let text = "Dieser Text bleibt bei einem Schreibfehler erhalten."
            editor.editComment(text)
            disk.failWrites = true
            try f.tap()
            let route = try ReminderPushHandoff(f)
            let original = try #require(f.session)
            try await dataSafetyEventually("Der fehlgeschlagene Checkpoint muss einen Retry anbieten.") {
                window.handoff.checkpointFailed
            }
            #expect(window.handoff.hasPendingRequest && !window.handoff.isTransitioning)
            #expect(window.handoff.activeSessionID == window.session.request.id)
            #expect(editor.canEdit && editor.errorMessage != nil)
            #expect(editor.content.comment == text)
            #expect(!window.session.shouldDismiss)
            let failedWrite = try await RatingDraftStore(rootURL: f.resources.rootURL).load(key: window.key)
            #expect(failedWrite == nil)
            let revised = text + "\nNoch vor dem Wiederholen ergänzt."
            editor.editComment(revised)
            #expect(editor.content.comment == revised)
            disk.failWrites = false
            try f.tap()
            f.inbox.resumeDeliveryAfterRefresh()
            #expect(f.inbox.pendingCount == 1 && route.starts == 0)
            #expect(window.handoff.checkpointFailed && window.dismissals.value == 0)
            #expect(disk.writes == 0 && f.opened.isEmpty)
            let retained = f.inbox.reminderOpenings.session(for: route.request, movies: f.movies,
                users: f.users, nights: f.nights, owner: f.owner)
            #expect(retained === original)

            window.handoff.retry()
            try await window.dismissals.wait()
            #expect(window.session.editor === editor)
            #expect(f.session === original)
            #expect(!window.handoff.checkpointFailed && route.starts == 0)
            try await window.checkFile(revised, in: f)
            window.session.didDisappear()
            window.didDismiss()
            try await route.verifySingleOpening(in: f)
        }
    }
}
