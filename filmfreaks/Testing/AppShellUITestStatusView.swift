#if DEBUG
internal import SwiftUI

@MainActor
struct AppShellUITestStatusView: View {
    @ObservedObject var movieStore: MovieStore
    @ObservedObject var userStore: UserStore
    @ObservedObject var shellState: AppShellState
    @ObservedObject var pushInbox: AppPushInbox

    var body: some View {
        HStack(spacing: 3) {
            Text(shellState.selectedTab.rawValue).accessibilityIdentifier("shell.fixture.selectedTab")
            Text(movieStore.currentGroupId ?? "local").accessibilityIdentifier("shell.fixture.groupID")
            Text(movieStore.ratingWriteContext.activationID.uuidString).accessibilityIdentifier("shell.fixture.activationID")
            Text(userStore.selectedUser?.name ?? "Kein Profil").accessibilityIdentifier("shell.fixture.profileName")
            Text("\(shellState.moviesPath.count)").accessibilityIdentifier("shell.fixture.moviePathCount")
            Text(shellState.movieSelection?.movieID.uuidString ?? "none")
                .accessibilityIdentifier("shell.fixture.selectedMovieID")
            Text(shellState.isMovieCollectionPresented ? "collection" : "detail")
                .accessibilityIdentifier("shell.fixture.moviePresentation")
            Text("\(shellState.clubPath.count)").accessibilityIdentifier("shell.fixture.clubPathCount")
            Text("\(shellState.statsPath.count)").accessibilityIdentifier("shell.fixture.statsPathCount")
            Text("\(shellState.settingsPath.count)").accessibilityIdentifier("shell.fixture.settingsPathCount")
            Text("\(pushInbox.pendingCount)").accessibilityIdentifier("shell.fixture.pendingPushCount")
            Text("\(movieStore.movies.first { $0.id == AppShellUITestFixture.movieID }?.ratings.count ?? 0)")
                .accessibilityIdentifier("shell.fixture.submittedRatingCount")
        }
        .font(.system(size: 5))
        .lineLimit(1)
        .accessibilityElement(children: .contain)
    }
}
#endif
