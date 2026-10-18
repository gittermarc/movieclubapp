#if DEBUG
internal import SwiftUI

struct AppShellUITestAvatarControls: View {
    @ObservedObject var avatars: AppShellUITestAvatars
    let onChange: () -> Void

    var body: some View {
        VStack(spacing: 1) {
            HStack {
                Text(avatars.state).accessibilityIdentifier("shell.fixture.avatar.state")
                Text("\(avatars.reads)").accessibilityIdentifier("shell.fixture.avatar.reads")
                Text("\(avatars.publications)").accessibilityIdentifier("shell.fixture.avatar.publications")
                Button("Avatar freigeben") { Task { await avatars.source.release() } }
                    .accessibilityIdentifier("shell.fixture.avatar.release")
                Button("Avatar wechseln", action: onChange)
                    .accessibilityIdentifier("shell.fixture.avatar.change")
            }
            Text(avatars.identity).accessibilityIdentifier("shell.fixture.avatar.identity")
            Text(avatars.url).accessibilityIdentifier("shell.fixture.avatar.url")
            if AppShellUITestConfiguration.probesClubLayout {
                Text(avatars.target).accessibilityIdentifier("shell.fixture.avatar.target")
            }
        }
        .font(.system(size: 5))
    }
}
#endif
