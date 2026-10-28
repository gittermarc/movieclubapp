import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightReminderRemovalStatusTests {
    @Test func blockedSettingsReadDoesNotConfirmRemovalFromFilteredPendingEvidence() async throws {
        let f = try ReminderUIFixture()
        _ = try await f.preferences.set(f.values.command(), admission: f.admission,
            source: f.source, now: f.values.now)
        await f.reconciler.waitUntilIdle()
        _ = try await f.preferences.set(MovieNightReminderCommand(operationID: UUID(),
            key: f.values.key, leadTime: .off), admission: f.admission,
            source: f.source, now: f.values.now)
        await f.reconciler.waitUntilIdle()
        let choice = try #require(f.preferences.snapshot().first)
        let plan = try #require(f.reconciler.state.plan)
        // confirmedPending contains only desired requests. For Off it is empty
        // even when an old request could not be removed during a blocked read.
        let blocked = MovieNightReminderSystemState(phase: .blocked, plan: plan,
            confirmedPending: [], pendingObservedAt: f.values.now,
            issues: ["Systementfernung und Berechtigung sind nicht bestätigt."])
        let status = MovieNightReminderStatus.project(choice: choice, system: blocked,
            permission: .failed("Temporärer Lesefehler"))
        #expect(status.kind == .off)
        #expect(status.detail.contains("Entfernung beim System ist noch nicht bestätigt"))
        #expect(status.detail.contains("Ein alter Hinweis kann"))
    }
}
