#if DEBUG && targetEnvironment(simulator)
import Foundation
internal import SwiftUI

/// The buttons are siblings of the real shell. Both samples read the mounted
/// model. No fixture action restores focus, rewrites an anchor or reloads a row.
@MainActor
struct AppShellUITestSearchThemeControls: View {
    let fixture: AppShellUITestFixture
    let trace: AppShellUITestSearchTrace
    @State private var baseline: SearchThemeEvidence?
    @State private var comparison = "idle"

    var body: some View {
        HStack(spacing: 6) {
            Button("Design") {
                baseline = SearchThemeEvidence(fixture, trace)
                comparison = "baseline"
                let display = fixture.displaySettings
                display.applyPreset(display.surfaceStyle == .redCarpet ? .driveIn : .redCarpet)
            }
            .accessibilityIdentifier("shell.fixture.searchTheme.change")
            Button("Prüfen") {
                let current = SearchThemeEvidence(fixture, trace)
                comparison = baseline == current ? "unchanged" : "changed"
            }
            .accessibilityIdentifier("shell.fixture.searchTheme.compare")
            value("result", comparison)
            value("pages", baseline?.pageLabel ?? "-")
            value("focus", baseline?.focus ?? "-")
            value("anchor", baseline?.resultAnchor.map { String($0) } ?? "-")
        }
        .font(.system(size: 10))
        .buttonStyle(.bordered)
        .controlSize(.small)
        .frame(maxWidth: .infinity, minHeight: 28)
        .accessibilityElement(children: .contain)
    }

    private func value(_ name: String, _ text: String) -> some View {
        Text(verbatim: text).accessibilityIdentifier("shell.fixture.searchTheme." + name)
    }
}
#endif
