#if DEBUG
import Foundation

/// Captured only at explicit comparison points. Native navigation and the real poster
/// client are observed in place. A new task with the same deadline must not pass.
nonisolated struct AppShellUITestClubThemeEvidence: Equatable {
    let storeID: String
    let context: ClubHomeContext
    let tab: String
    let pathCount: Int
    let night: ClubHomeMovieNightSnapshot
    let pendingIDs: [UUID]
    let missingIDs: [UUID]
    let deadline: Date
    let boundaryID: UUID?
    let posterID: String
    let target: String
    let posterLoads: Int
    let refreshes: Int
    let pushes: Int
    let data: AppShellUITestClubReadEvidence

    @MainActor
    init?(fixture: AppShellUITestFixture, artwork: AppShellUITestArtwork) {
        guard let snapshot = fixture.clubHomeModel.snapshot,
              let selected = snapshot.context.selectedUserID, selected == fixture.userStore.selectedUser?.id,
              let night = snapshot.nextMovieNight,
              night.event.id == AppShellUITestClubData.nextNightID,
              let current = try? AppShellUITestClubReadEvidence(fixture: fixture) else { return nil }
        let pending = fixture.movieNightClock?.pendingBoundaryID
        guard fixture.movieNightClock == nil || pending != nil else { return nil }
        storeID = fixture.storeIdentity
        context = snapshot.context
        tab = fixture.shellState.selectedTab.rawValue
        pathCount = fixture.shellState.clubPath.count
        self.night = night
        pendingIDs = snapshot.pendingResponseEventIDs
        missingIDs = snapshot.missingRatingMovieIDs
        deadline = snapshot.nextRefreshAt
        boundaryID = pending
        posterID = artwork.publicationIdentity
        target = artwork.publicationTarget
        posterLoads = artwork.posterRequestCount
        refreshes = fixture.coordinatedRefreshCount
        pushes = fixture.pushEnqueueCount
        data = current
    }
}
#endif
