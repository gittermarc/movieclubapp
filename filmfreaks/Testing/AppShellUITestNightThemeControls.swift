#if DEBUG && targetEnvironment(simulator)
import Foundation
internal import SwiftUI

/// Passive count of actual calendar rebuilds. It never publishes or requests an update.
@MainActor
final class NightThemeCalendarTrace {
    private(set) var updates = 0
    func recordUpdate() { updates += 1 }
}

private nonisolated struct NightThemeCalendarTraceKey: EnvironmentKey {
    static var defaultValue: NightThemeCalendarTrace? { nil }
}

extension EnvironmentValues {
    var nightThemeCalendarTrace: NightThemeCalendarTrace? {
        get { self[NightThemeCalendarTraceKey.self] }
        set { self[NightThemeCalendarTraceKey.self] = newValue }
    }
}

/// Compare at explicit checkpoints, after XCTest has seen the resolved palette.
/// The test strip remains a sibling of the mounted production shell.
@MainActor
struct AppShellUITestNightThemeControls: View {
    let fixture: AppShellUITestFixture
    @State private var baseline: NightThemeEvidence?
    @State private var comparison = "idle"

    var body: some View {
        HStack(spacing: 8) {
            Button("Design") {
                baseline = try? NightThemeEvidence(fixture)
                comparison = baseline == nil ? "unavailable" : "baseline"
                let display = fixture.displaySettings
                display.applyPreset(display.surfaceStyle == .redCarpet ? .driveIn : .redCarpet)
            }
            .accessibilityIdentifier("shell.fixture.night.theme")
            Button("Prüfen") {
                guard let baseline, let current = try? NightThemeEvidence(fixture) else {
                    comparison = "unavailable"
                    return
                }
                comparison = current == baseline ? "unchanged" : "changed"
            }
            .accessibilityIdentifier("shell.fixture.night.compare")
            Text(verbatim: comparison)
                .accessibilityIdentifier("shell.fixture.night.evidence")
        }
        .font(.system(size: 10))
        .buttonStyle(.bordered)
        .controlSize(.small)
    }
}

private nonisolated struct NightThemeEvidence: Equatable {
    let storeID: String
    let group: String?
    let member: UUID?
    let events: [String: [MovieNightEvent]]
    let answers: [String: [MovieNightResponse]]
    let polls: [String: [MovieNightPoll]]
    let ballots: [String: [MovieNightPollBallot]]
    let filters: [String: [MovieRoulettePreset]]
    let completion: String
    let deadline: Date?
    let boundary: UUID?
    let clockWaits: Int?
    let calendarUpdates: Int?
    let refreshes: Int
    let pushes: Int
    let preferences: UUID?
    let notificationWrites: Int?
    let permissionRequests: Int?
    let data: AppShellUITestClubReadEvidence

    @MainActor
    init(_ fixture: AppShellUITestFixture) throws {
        let nights = fixture.movieNightStore
        storeID = fixture.storeIdentity
        group = fixture.movieStore.currentGroupId
        member = fixture.userStore.selectedUser?.id
        events = nights.eventsByGroup
        answers = nights.responsesByGroup
        polls = nights.pollsByGroup
        ballots = nights.pollBallotsByGroup
        filters = nights.presetsByGroup
        completion = fixture.completionControl.operationID
        deadline = fixture.clubHomeModel.snapshot?.nextRefreshAt
        boundary = fixture.movieNightClock?.pendingBoundaryID
        clockWaits = fixture.movieNightClock?.waitCount
        calendarUpdates = fixture.nightThemeCalendarTrace?.updates
        refreshes = fixture.coordinatedRefreshCount
        pushes = fixture.pushEnqueueCount
        preferences = fixture.personalReminders?.preferences.revision
        notificationWrites = fixture.personalReminders?.client.writeAttempts
        permissionRequests = fixture.personalReminders?.client.permissionRequests
        data = try AppShellUITestClubReadEvidence(fixture: fixture)
    }
}
#endif
