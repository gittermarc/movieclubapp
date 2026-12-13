#if DEBUG
import Combine
import Foundation
internal import SwiftUI

/// Suspend only the first store load, without blocking a worker thread.
/// The real persistence actor still reads and validates the snapshot.
@MainActor
final class AppShellUITestReminderReadGate: ObservableObject {
    @Published private(set) var waiting = false
    private let gate = AppShellUITestRefreshGate()

    var beforeInitialLoad: (@MainActor () async -> Void)? {
        guard AppShellUITestConfiguration.holdsReminderRead else { return nil }
        return { [weak self] in
            guard let self else { return }
            self.gate.hold()
            self.waiting = true
            await self.gate.wait()
            self.waiting = false
        }
    }

    func release() {
        gate.release()
    }
}

@MainActor
struct AppShellUITestReminderReadControls: View {
    @ObservedObject var gate: AppShellUITestReminderReadGate

    var body: some View {
        HStack {
            Text(gate.waiting ? "1" : "0")
                .accessibilityIdentifier("shell.fixture.reminders.readHeld")
            Button("Filmabende laden", action: gate.release)
                .accessibilityIdentifier("shell.fixture.reminders.releaseRead")
                .disabled(!gate.waiting)
        }
    }
}
#endif
