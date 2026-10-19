#if DEBUG
internal import SwiftUI

struct AppShellUITestArtworkControls: View {
    @ObservedObject var artwork: AppShellUITestArtwork

    var body: some View {
        VStack(spacing: 2) {
            HStack {
                Text(artwork.state).accessibilityIdentifier("shell.fixture.artwork.state")
                Button("Bild freigeben") { Task { await artwork.source.release() } }
                    .buttonStyle(.bordered)
                    .accessibilityIdentifier("shell.fixture.artwork.release")
            }
            Text(artwork.publicationIdentity).accessibilityIdentifier("shell.fixture.artwork.identity")
            Text(artwork.publicationURL).accessibilityIdentifier("shell.fixture.artwork.url")
            if AppShellUITestConfiguration.probesClubLayout {
                Text(artwork.publicationTarget).accessibilityIdentifier("shell.fixture.artwork.target")
            }
            if AppShellUITestConfiguration.clubArtworkScenario == "browsing" {
                Button("Lokalen Bildcache leeren (\(artwork.cacheClearCount))") { Task { await artwork.clearImages() } }
                    .font(.caption)
                    .buttonStyle(.bordered)
                    .accessibilityIdentifier("shell.fixture.artwork.clear")
            }
        }
        .font(.system(size: 6))
    }
}
#endif
