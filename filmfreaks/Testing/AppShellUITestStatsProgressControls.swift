#if DEBUG
internal import SwiftUI

struct AppShellUITestStatsProgressControls: View {
    @ObservedObject var source: AppShellUITestStatsProgress
    var display: DisplaySettings? = nil

    var body: some View {
        VStack(spacing: 2) {
            HStack {
                Text("\(source.selectedPersonCount)")
                    .accessibilityIdentifier("shell.fixture.stats.selectedPeople")
                Text("\(source.loadCount)")
                    .accessibilityIdentifier("shell.fixture.stats.loads")
                if let display, AppShellUITestConfiguration.statsCinemaPreset != nil {
                    StatsFixtureThemeSwitch(display: display)
                }
            }
            HStack {
                Button("Personen freigeben") { source.complete() }
                    .accessibilityIdentifier("shell.fixture.stats.release")
                Button("Personenfehler") { source.complete(fails: true) }
                    .accessibilityIdentifier("shell.fixture.stats.fail")
            }
            .buttonStyle(.bordered)
        }
        .font(.system(size: 8))
    }
}

private struct StatsFixtureThemeSwitch: View {
    @ObservedObject var display: DisplaySettings

    var body: some View {
        Button("Design wechseln") {
            display.applyPreset(display.surfaceStyle == .redCarpet ? .driveIn : .redCarpet)
        }
        .accessibilityIdentifier("shell.fixture.stats.theme")
        .accessibilityValue(Text(verbatim: display.surfaceStyle.rawValue))
    }
}
#endif
