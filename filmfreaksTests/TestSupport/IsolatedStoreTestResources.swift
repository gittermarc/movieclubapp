import Foundation
@testable import filmfreaks

/// Every invocation has its own files and preferences, including in parallel Swift tests.
/// Both success and failure paths drain writes before removing the fixture directory.
@MainActor
func withIsolatedMovieNightStore(
    _ operation: @MainActor (MovieNightStore) async throws -> Void
) async throws {
    let resources = DataSafetyResources(component: "movie-night-test")
    let store = MovieNightStore(
        useCloud: false,
        persistence: MovieNightLocalPersistence(baseDirectory: resources.rootURL),
        defaults: resources.defaults
    )
    do {
        try await operation(store)
        await store.flushPendingPersistence()
        try resources.dispose()
    } catch {
        await store.flushPendingPersistence()
        try? resources.dispose()
        throw error
    }
}

@MainActor
func withIsolatedMovieStore(
    _ operation: @MainActor (MovieStore) async throws -> Void
) async throws {
    let resources = DataSafetyResources(component: "movie-test")
    let store = MovieStore(useCloud: false, dependencies: MovieStoreDependencies(
        persistence: resources.persistence, defaults: resources.defaults,
        networkIsAvailable: { false }, automaticallyStartCloudSync: false
    ))
    do {
        try await operation(store)
        try resources.dispose()
    } catch {
        try? resources.dispose()
        throw error
    }
}
