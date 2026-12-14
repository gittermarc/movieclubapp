#if DEBUG
internal import SwiftUI

/// One test-only row above the real shell. Keep it mounted through rotation,
/// width changes and text changes. No overlay can intercept a calendar tap.
@MainActor
struct AppShellUITestCalendarPanel: View {
    @ObservedObject var fixture: AppShellUITestFixture
    let prepared: Bool

    var body: some View {
        HStack(spacing: 4) {
            VStack(spacing: 1) {
                if let error = fixture.preparationError ?? fixture.continuationPreparationError {
                    Text(error).accessibilityIdentifier("shell.fixture.error")
                } else if fixture.clubDataReady && prepared {
                    Text("Isolierte produktive Shell").accessibilityIdentifier("shell.fixture.ready")
                } else {
                    Text("Club-Testdaten werden geladen").accessibilityIdentifier("shell.fixture.preparing")
                }
                Text(verbatim: fixture.storeIdentity)
                    .accessibilityIdentifier("shell.fixture.storeIdentity")
            }
            .font(.system(size: 6))
            .lineLimit(1)
            .fixedSize(horizontal: true, vertical: false)
            AppShellUITestPlanningControls(fixture: fixture)
                .controlSize(.small)
        }
        .frame(height: 32)
        .background(.bar)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("shell.fixture.calendar.panel")
    }
}
#endif
