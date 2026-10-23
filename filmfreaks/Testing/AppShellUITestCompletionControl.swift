#if DEBUG
import Combine
import Foundation
internal import SwiftUI

/// Local faults/gates only in the existing explicitly isolated shell fixture.
@MainActor
final class AppShellUITestCompletionControl: ObservableObject {
    nonisolated enum Failure: Error { case interrupted }
    let ticket = GroupDiscoveryTicket(requestID: UUID(), runtimeID: UUID(), contextRevision: UUID())
    static var isEnabled: Bool { AppShellUITestConfiguration.clubScenario.hasPrefix("night-completion") }
    @Published private(set) var step = "idle"
    @Published private(set) var operationID = "none"
    private var failedOnce = false
    private var waiter: CheckedContinuation<Void, Never>?

    func reached(_ boundary: MovieNightCompletionOutcome.Boundary) async throws {
        step = boundary.rawValue
        if boundary == .movie, AppShellUITestConfiguration.clubScenario == "night-completion-retry", !failedOnce {
            failedOnce = true
            throw Failure.interrupted
        }
        if boundary == .intent, AppShellUITestConfiguration.clubScenario == "night-completion-held" {
            await withCheckedContinuation { waiter = $0 }
        }
    }

    func release() { waiter?.resume(); waiter = nil }
    func record(_ id: UUID?) { operationID = id?.uuidString ?? "none" }
}

struct AppShellUITestCompletionControls: View {
    @ObservedObject var control: AppShellUITestCompletionControl
    let openCalendar: () -> Void

    var body: some View {
        HStack(spacing: 4) {
            Text(control.step).accessibilityIdentifier("shell.fixture.completion.step")
            Text(control.operationID).accessibilityIdentifier("shell.fixture.completion.operation")
            Button("Fortsetzen", action: control.release).accessibilityIdentifier("shell.fixture.completion.release")
            Button("Kalender", action: openCalendar).accessibilityIdentifier("shell.fixture.completion.calendar")
        }
        .font(.system(size: 6))
    }
}
#endif
