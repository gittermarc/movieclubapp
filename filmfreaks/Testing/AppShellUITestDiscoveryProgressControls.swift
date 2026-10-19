#if DEBUG
internal import SwiftUI

struct AppShellUITestDiscoveryProgressControls: View {
    @ObservedObject var source: AppShellUITestDiscoveryProgress

    var body: some View {
        VStack(spacing: 2) {
            HStack {
                Text("\(source.counts[.topRated, default: 0])")
                    .accessibilityIdentifier("shell.fixture.discovery.topRated.count")
                Text("\(source.counts[.popular, default: 0])")
                    .accessibilityIdentifier("shell.fixture.discovery.popular.count")
            }
            HStack {
                Button("Top Fehler") { source.complete(.topRated, fails: true) }
                    .accessibilityIdentifier("shell.fixture.discovery.topRated.fail")
                Button("Top freigeben") { source.complete(.topRated) }
                    .accessibilityIdentifier("shell.fixture.discovery.topRated.release")
                Button("Beliebt freigeben") { source.complete(.popular) }
                    .accessibilityIdentifier("shell.fixture.discovery.popular.release")
            }
            .buttonStyle(.bordered)
        }
        .font(.system(size: 8))
    }
}
#endif
