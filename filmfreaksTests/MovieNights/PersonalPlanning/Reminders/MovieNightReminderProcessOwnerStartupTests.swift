import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightReminderProcessOwnerStartupTests {
    @Test(arguments: ["term", "note", "movie", "completion", "cancel", "decline"])
    func aConcreteCacheContradictionBlocksAnUnselectedArchiveAfterRestart(kind: String) async throws {
        try await withPlanningFixture { f in
            let r = try await ReminderOwnerFixture(f)
            r.confirmSources()
            await r.waitUntilIdle()
            f.activate("completion-other")
            await r.waitUntilIdle()
            #expect(r.client.pendingValues.count == 1)
            // Model persisted cache values discovered by a new process, without
            // granting the old process a mutation publication or fresh read.
            f.nights.reminderDomainDidChange = nil
            var changed = r.event
            switch kind {
            case "term": changed.proposedStart = changed.proposedStart.addingTimeInterval(600)
            case "note": changed.note = "Ein neuer gespeicherter Hinweis"
            case "movie": changed.suggestedMovie?.title = "Ein anderer Film"
            case "completion":
                changed.completionPayload = try MovieNightCompletionPayload(MovieNightCompletion(
                    eventID: changed.id, groupID: changed.groupId, completedAt: r.now,
                    actorUserID: f.member.id, watchedDate: r.now))
            case "cancel": changed.status = .cancelled
            default:
                f.nights.responsesByGroup[f.group] = [try PlanningTestSupport.bound(.declined,
                    event: changed, userID: f.member.id)]
            }
            f.nights.eventsByGroup[f.group] = [changed]
            let client = MovieNightReminderSystemFake()
            client.pendingValues = r.client.pendingValues
            let permissions = NotificationsPermissionManager(settings: { .authorized }, requestAuthorization: { true })
            let restarted = MovieNightReminderProcessOwner(movies: f.movies, users: f.users,
                nights: f.nights, groups: r.groups, preferences: r.preferences, ledger: r.ledger,
                client: client, permissions: permissions, now: { r.now },
                allowsRuntime: { true }, observesSystem: false)

            await restarted.reconciler.waitUntilIdle()

            #expect(client.pendingValues.isEmpty)
            let choices = try r.preferences.snapshot()
            #expect(choices.first?.endReason == nil)
            let trust = try r.ledger.read()
            #expect(!trust.checkpoints.contains { $0.key == r.key })
            #expect(restarted.didCheckInitialReminderCache)
        }
    }

    @Test func absenceFromStartupCacheIsNotInventedAsADeletionFact() async throws {
        try await withPlanningFixture { f in
            let r = try await ReminderOwnerFixture(f)
            r.confirmSources()
            await r.waitUntilIdle()
            f.activate("completion-other")
            await r.waitUntilIdle()
            f.nights.reminderDomainDidChange = nil
            f.nights.eventsByGroup[f.group] = []
            let client = MovieNightReminderSystemFake()
            client.pendingValues = r.client.pendingValues
            let permissions = NotificationsPermissionManager(settings: { .authorized }, requestAuthorization: { true })
            let restarted = MovieNightReminderProcessOwner(movies: f.movies, users: f.users,
                nights: f.nights, groups: r.groups, preferences: r.preferences, ledger: r.ledger,
                client: client, permissions: permissions, now: { r.now },
                allowsRuntime: { true }, observesSystem: false)

            await restarted.reconciler.waitUntilIdle()

            #expect(client.pendingValues.count == 1)
            let choices = try r.preferences.snapshot()
            #expect(choices.first?.endReason == nil)
            let trust = try r.ledger.read()
            #expect(trust.checkpoints.contains { $0.key == r.key })
        }
    }

    @Test func aCheckpointForAnotherRouteCannotBeReusedAfterAGroupSwitch() async throws {
        try await withPlanningFixture { f in
            let r = try await ReminderOwnerFixture(f)
            r.confirmSources()
            await r.waitUntilIdle()
            try r.ledger.update { value in
                for index in value.checkpoints.indices {
                    value.checkpoints[index].routeSignature = "a-different-confirmed-route"
                }
            }
            f.activate("completion-other")
            await r.waitUntilIdle()
            #expect(r.client.pendingValues.isEmpty)
            let choices = try r.preferences.snapshot()
            #expect(choices.first?.endReason == nil)
        }
    }
}
