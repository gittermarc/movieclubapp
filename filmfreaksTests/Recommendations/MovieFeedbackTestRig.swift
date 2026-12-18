import Foundation
import Testing
@testable import filmfreaks

/// Real domain activations and one temporary Application Support equivalent.
/// A second owner is only used to simulate opening the same files after launch.
@MainActor
final class MovieFeedbackTestRig {
    let resources: DataSafetyResources
    let movies: MovieStore
    let users: UserStore
    let files: MovieFeedbackTestFiles
    let disk: MovieFeedbackDisk

    init(groupID: String? = "kino-nord") throws {
        let runtime = DataSafetyRuntime.currentSnapshot
        try #require(runtime.launchDecision.mode == .testing)
        try #require(runtime.requiresIsolation && !runtime.allowsLiveServices)
        let resources = DataSafetyResources(component: "movie-feedback")
        self.resources = resources
        let movies = MovieStore(useCloud: false, dependencies: MovieStoreDependencies(
            persistence: resources.persistence, defaults: resources.defaults,
            networkIsAvailable: { false }, automaticallyStartCloudSync: false,
            automaticallyLoadInitialCloudData: false,
            quickAddNow: { Date(timeIntervalSince1970: 1_700_000_000) },
            automaticallyEnrichMovieMetadata: false))
        self.movies = movies
        users = UserStore(useCloud: false, persistence: resources.persistence, defaults: resources.defaults,
                          automaticallyLoadInitialCloudData: false,
                          notificationIdentity: CompletionNotificationIdentity(),
                          contextProvider: { movies.ratingWriteContext })
        let files = MovieFeedbackTestFiles()
        self.files = files
        disk = MovieFeedbackDisk(root: resources.rootURL, files: files)
        activate(groupID)
    }

    func activate(_ groupID: String?) {
        movies.activateGroup(id: groupID, name: nil, refresh: false)
        users.activate(context: movies.ratingWriteContext)
        users.users = [MovieTasteClubFixture.strict, MovieTasteClubFixture.generous]
        users.selectedUser = MovieTasteClubFixture.strict
    }

    func makeStore() -> MovieFeedbackStore {
        MovieFeedbackStore(movies: movies, users: users, disk: disk)
    }

    func loadedContext(_ store: MovieFeedbackStore) async throws -> MovieFeedbackContext {
        try await dataSafetyEventually("No owner for the active member") { store.context != nil }
        let current = try #require(store.context)
        await store.load(context: current)
        try #require(store.context == current)
        try #require(store.state.error == nil)
        try #require(store.state.snapshot != nil)
        return current
    }

    func dispose() {
        files.gate.release()
        do { try resources.dispose() }
        catch { Issue.record("Feedback fixture cleanup failed: \(error)") }
    }
}
