#if DEBUG
internal import SwiftUI

/// A sibling of the real shell. It never writes the selected movie or the user's list mode.
@MainActor
struct AppShellUITestLibraryPanel: View {
    @ObservedObject var fixture: AppShellUITestFixture
    @ObservedObject var display: DisplaySettings

    var body: some View {
        VStack(spacing: 0) {
            AppShellUITestStatusView(movieStore: fixture.movieStore, userStore: fixture.userStore,
                                     shellState: fixture.shellState, pushInbox: fixture.pushInbox)
            HStack(spacing: 5) {
                if let error = fixture.preparationError {
                    Text(error).accessibilityIdentifier("shell.fixture.error")
                } else if fixture.clubDataReady {
                    Text("Bereit").accessibilityIdentifier("shell.fixture.ready")
                }
                Text("\(fixture.detailInstances.count)").accessibilityIdentifier("shell.fixture.detailInstanceCount")
                Text("\(fixture.detailPeakCount)").accessibilityIdentifier("shell.fixture.detailPeakCount")
                Text(fixture.forcedWidth.map { String(Int($0)) } ?? "window")
                    .accessibilityIdentifier("shell.fixture.width")
                Button("Design") {
                    display.applyPreset(display.surfaceStyle == .redCarpet ? .driveIn : .redCarpet)
                }
                .accessibilityIdentifier("shell.fixture.library.theme")
                Button("Zahl") { display.showRatings.toggle() }
                    .accessibilityIdentifier("shell.fixture.library.ratings")
                Button("Quelle") {
                    display.ratingDisplayMode = display.ratingDisplayMode == .ratingAverage
                        ? .fazitAverage : .ratingAverage
                }
                .accessibilityIdentifier("shell.fixture.library.source")
                Button("Breite") { fixture.forcedWidth = fixture.forcedWidth == nil ? 540 : nil }
                    .accessibilityIdentifier("shell.fixture.library.width")
            }
            .font(.system(size: 9))
            .buttonStyle(.bordered)
            .controlSize(.small)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 2)
        .background(.bar)
        .accessibilityElement(children: .contain)
    }
}
#endif
