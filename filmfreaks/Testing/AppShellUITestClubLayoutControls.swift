#if DEBUG
internal import SwiftUI

/// Opt-in controls constrain the real shell and its real Club contents.
struct AppShellUITestClubLayoutControls: View {
    @ObservedObject var fixture: AppShellUITestFixture

    var body: some View {
        HStack(spacing: 4) {
            Button("Schmal") { fixture.forcedWidth = 540 }
                .accessibilityIdentifier("shell.fixture.club.layout.narrow")
            Button("Fenster") { fixture.forcedWidth = nil }
                .accessibilityIdentifier("shell.fixture.club.layout.wide")
            Button("Schrift") { fixture.clubUsesLargeText.toggle() }
                .accessibilityIdentifier("shell.fixture.club.layout.text")
            Button("Laden", action: fixture.toggleClubRefreshPresentation)
                .accessibilityIdentifier("shell.fixture.club.layout.refresh")
        }
        .font(.system(size: 8))
        .buttonStyle(.bordered)
        .controlSize(.mini)
    }
}
#endif
