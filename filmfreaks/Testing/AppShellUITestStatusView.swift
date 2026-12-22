#if DEBUG
internal import SwiftUI

@MainActor
struct AppShellUITestStatusView: View {
    @ObservedObject var movieStore: MovieStore
    @ObservedObject var userStore: UserStore
    @ObservedObject var shellState: AppShellState
    @ObservedObject var pushInbox: AppPushInbox

    private var openedAcceptanceEvent: String {
        guard case let .movieNight(selection)? = shellState.clubPath.last,
              selection.isCurrent(in: movieStore.ratingWriteContext) else { return "none" }
        return selection.eventID.uuidString
    }

    var body: some View {
        #if targetEnvironment(simulator)
        if AppShellUITestConfiguration.testsDisplayPersistence && AppShellUITestConfiguration.usesClubHomeData {
            // The regular submittedRatingCount belongs to the unrated fixture movie.
            // Compare the actual reviewed film, including edits that preserve the count.
            let film = movieStore.movies.first { $0.id == AppShellUITestFixture.ratedMovieID }
            let own = film?.ratings.first { $0.reviewerId == userStore.selectedUser?.id }
            if let own, let updated = own.updatedAt {
                Text(verbatim: "\(own.id.uuidString)-\(updated.timeIntervalSince1970)")
                    .font(.system(size: 5))
                    .accessibilityIdentifier("shell.fixture.club.ratingRevision")
            }
        }
        #endif
        if AppShellUITestConfiguration.usesAcceptanceData {
            Text(verbatim: openedAcceptanceEvent)
                .font(.system(size: 5))
                .accessibilityIdentifier("shell.fixture.acceptance.openedEvent")
        }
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
