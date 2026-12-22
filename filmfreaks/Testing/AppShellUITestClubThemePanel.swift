#if DEBUG
import Foundation
internal import SwiftUI

/// Observe the resolved environment inside the shell root. The panel itself is a sibling.
struct AppShellUITestClubPaletteProbe: View {
    @Environment(\.colorScheme) private var scheme
    private var reader = AppearancePaletteReader()

    var body: some View {
        let style = reader.current?.style.rawValue ?? "missing"
        let resolved = scheme == .dark ? "dark" : "light"
        Text(verbatim: "\(style)-\(resolved)")
            .font(.system(size: 3))
            .foregroundStyle(Color.clear)
            .allowsHitTesting(false)
            .accessibilityIdentifier("shell.fixture.theme.resolved")
    }
}

/// A compact sibling of the real shell. Only isolated theme scenarios mount this panel.
struct AppShellUITestClubThemePanel: View {
    @ObservedObject var fixture: AppShellUITestFixture
    @ObservedObject var display: DisplaySettings
    @ObservedObject var shell: AppShellState
    @ObservedObject var artwork: AppShellUITestArtwork
    @State private var baseline: AppShellUITestClubThemeEvidence?
    @State private var comparison = "idle"

    private var openedNight: String {
        guard case let .movieNight(selection)? = shell.clubPath.last,
              selection.isCurrent(in: fixture.movieStore.ratingWriteContext) else { return "none" }
        return selection.eventID.uuidString
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 6) {
                if let error = fixture.preparationError {
                    Text(error).accessibilityIdentifier("shell.fixture.error")
                } else if fixture.clubDataReady {
                    Text("Bereit").accessibilityIdentifier("shell.fixture.ready")
                }
                Text(display.currentPreset?.rawValue ?? "custom")
                    .accessibilityIdentifier("shell.fixture.theme.active")
                Text(shell.selectedTab.rawValue)
                    .accessibilityIdentifier("shell.fixture.selectedTab")
                Text(artwork.state)
                    .accessibilityIdentifier("shell.fixture.artwork.state")
                Text(comparison)
                    .accessibilityIdentifier("shell.fixture.theme.comparison")
                Text("\(fixture.coordinatedRefreshCount)")
                    .accessibilityIdentifier("shell.fixture.refreshCount")
                Text("\(shell.clubPath.count)")
                    .accessibilityIdentifier("shell.fixture.clubPathCount")
                Text("\(fixture.detailInstances.count)")
                    .accessibilityIdentifier("shell.fixture.detailInstanceCount")
                Text("\(fixture.detailPeakCount)")
                    .accessibilityIdentifier("shell.fixture.detailPeakCount")
                Text("Film")
                    .accessibilityLabel(Text(verbatim: shell.movieSelection?.movieID.uuidString ?? "none"))
                    .accessibilityIdentifier("shell.fixture.selectedMovieID")
                Text("Termin")
                    .accessibilityLabel(Text(verbatim: openedNight))
                    .accessibilityIdentifier("shell.fixture.theme.event")
            }
            .font(.system(size: 7))

            HStack(spacing: 4) {
                Button("Design") {
                    display.applyPreset(display.currentPreset == .redCarpet ? .driveIn : .redCarpet)
                }
                .accessibilityIdentifier("shell.fixture.theme.switch")
                Button("Stand", action: compare)
                    .accessibilityIdentifier("shell.fixture.theme.sample")
                Button("Schmal") { fixture.forcedWidth = 350 }
                    .accessibilityIdentifier("shell.fixture.club.layout.narrow")
                Button("Breit") { fixture.forcedWidth = nil }
                    .accessibilityIdentifier("shell.fixture.club.layout.wide")
                Button("Testfilm") { shell.request(.movie(AppShellUITestFixture.movieID)) }
                    .accessibilityIdentifier("shell.fixture.theme.movie")
            }
            .font(.system(size: 9))
            .buttonStyle(.bordered)
            .controlSize(.small)
        }
        .padding(.vertical, 2)
        .frame(maxWidth: .infinity)
        .background(.bar)
        .accessibilityElement(children: .contain)
    }

    private func compare() {
        guard let value = AppShellUITestClubThemeEvidence(fixture: fixture, artwork: artwork) else {
            comparison = "unavailable"
            return
        }
        guard let baseline else {
            self.baseline = value
            comparison = "baseline"
            return
        }
        comparison = value == baseline ? "same-\(display.surfaceStyle.rawValue)" : "changed"
    }
}
#endif
