#if DEBUG
internal import SwiftUI

/// Stable height keeps the measured viewport fixed across phase changes.
/// The test queries a real club action and the native stats host separately.
struct PerformanceControls: View {
    @ObservedObject var run: PerformanceRun
    @ObservedObject var shell: AppShellState

    private var phase: String {
        if run.state == "club", run.pending, shell.selectedTab == .stats { return "stats" }
        return run.state
    }

    var body: some View {
        HStack(spacing: 8) {
            Text(verbatim: phase).accessibilityIdentifier("perf.phase")
            Text(verbatim: shell.selectedTab.rawValue).accessibilityIdentifier("shell.fixture.selectedTab")
            if phase == "stats" {
                Button("Nachlauf") { Task { await run.finish() } }
                    .accessibilityIdentifier("perf.finish")
            } else if phase == "complete", shell.selectedTab == .movies {
                Button("Strecke beenden") { run.didScroll() }
                    .accessibilityIdentifier("perf.scroll.end")
            } else if phase == "scrolled" {
                Text("Messwerte")
                    .accessibilityLabel(Text(verbatim: run.json))
                    .accessibilityIdentifier("perf.metrics")
            } else if phase == "error" {
                Text("Messfehler")
                    .accessibilityLabel(Text(verbatim: run.problem))
                    .accessibilityIdentifier("perf.error")
            }
        }
        .font(.caption)
        .dynamicTypeSize(.large)
        .buttonStyle(.bordered)
        .frame(height: 44)
        .accessibilityElement(children: .contain)
    }
}
#endif
