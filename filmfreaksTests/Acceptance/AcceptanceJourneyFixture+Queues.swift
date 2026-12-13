import Foundation
@testable import filmfreaks

@MainActor
extension AcceptanceJourneyFixture {
    func installQueues() {
        let movies = self.movies!
        movies.cloudSyncCoordinator = MovieCloudSyncCoordinator(cloudStore: movieTransport,
            contextProvider: { movies.ratingWriteContext }, beginSync: {}, endSync: {},
            networkIsAvailable: { [movieTransport] in movieTransport.online },
            pendingCountDidChange: { _, _ in }, batchDidSucceed: { _ in }, batchDidFail: { _, _ in },
            dirtyJournal: movies.movieDirtyJournal, waitForDebounce: { _ in throw CancellationError() })
        movies.restorePendingMovieCloudWritesForCurrentGroup()
        nightProbe.online = false
        let nights = self.nights!
        nights.cloudSyncCoordinator = nightProbe.coordinator(transport: nightTransport, journal: nightJournal,
            onACK: { [weak nights] in nights?.acknowledgeCompletion($0) })
        nights.cloudSyncCoordinator?.restorePendingChangesFromJournal()
    }
}
