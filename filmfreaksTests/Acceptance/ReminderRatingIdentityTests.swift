import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct ReminderRatingIdentityTests {
    @Test func profileRoundTripWhileWritingRetiresOnlyTheReminderAndPreservesTheDraft() async throws {
        try await withReminderRatingWindow { f, window, _, disk in
            let text = "Beim ursprünglichen Profil sichern"
            window.session.editor.editComment(text)
            let memberReads = f.process.members.requests
            let nightReads = f.process.nightReader.changesRequests
            disk.pauseNextWrite = true
            try f.tap()
            let route = try ReminderPushHandoff(f)
            let dismissal = Task { try await window.dismissals.wait() }
            try await disk.operationGate.whileHeld(operation: dismissal) {
                let attempt = try #require(f.session)
                #expect(attempt.check(.beforeResolution) == nil)
                #expect(f.namesake.id != f.member.id && f.namesake.name == f.member.name)
                f.users.selectedUser = f.namesake
                f.users.selectedUser = f.member
                #expect(attempt.isRetired && attempt.needsProfileSelection)
                #expect(window.session.editor.content.comment == text)
                #expect(route.starts == 0 && window.dismissals.value == 0)
                PushDeepLinkRouter.route(userInfo: ["groupId": f.group, "kind": "movie",
                    "movieId": f.watched.id.uuidString], inbox: f.inbox)
                #expect(f.inbox.pendingCount == 2)
            }
            let next = try #require(f.inbox.nextRequest)
            #expect(next.personalReminder == nil && next.movieID == f.watched.id)
            try await window.checkFile(text, in: f)
            let foreign = RatingDraftKey(groupId: f.group, movieId: f.watched.id, reviewerId: f.namesake.id)
            let unrelated = try await RatingDraftStore(rootURL: f.resources.rootURL).load(key: foreign)
            #expect(unrelated == nil)
            window.session.didDisappear()
            window.didDismiss()
            try await route.finish()
            #expect(f.failure != nil && f.opened.isEmpty)
            #expect(f.navigation.clubPath.isEmpty)
            #expect(f.users.selectedUser?.id == f.member.id)
            #expect(!f.inbox.deliveryPaused)
            #expect(f.process.members.requests == memberReads)
            #expect(f.process.nightReader.changesRequests == nightReads)
            try f.tap()
            #expect(f.inbox.pendingCount == 1 && f.inbox.nextRequest == next)

            let ordinary = try ReminderPushHandoff(f)
            #expect(ordinary.request == next)
            try await ordinary.finish()
            #expect(f.navigation.movieSelection?.movieID == f.watched.id)
            #expect(f.navigation.movieSelection?.context == f.movies.ratingWriteContext)
            #expect(f.failure == nil && f.opened.isEmpty)
            #expect(f.inbox.pendingCount == 0)
            try await window.checkFile(text, in: f)
        }
    }
}
