#if DEBUG
internal import SwiftUI

struct AppShellUITestStatsProgressControls: View {
    @ObservedObject var source: AppShellUITestStatsProgress

    var body: some View {
        VStack(spacing: 2) {
            HStack {
                Text("\(source.selectedPersonCount)")
                    .accessibilityIdentifier("shell.fixture.stats.selectedPeople")
                Text("\(source.loadCount)")
                    .accessibilityIdentifier("shell.fixture.stats.loads")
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
#endif
