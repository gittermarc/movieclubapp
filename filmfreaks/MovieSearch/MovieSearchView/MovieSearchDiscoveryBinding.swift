import Foundation

nonisolated struct MovieSearchReadKey: Equatable, Sendable {
    let context: MovieRatingWriteContext
    let movies: UUID
    let members: UUID
    let scope: MovieTasteScope?
    let preferences: MovieSearchDiscoveryPreferences
}

nonisolated struct MovieSearchDiscoveryRead: Sendable {
    let key: MovieSearchReadKey
    let input: MovieSearchDiscoveryInput
    let request: MovieDiscoveryRequest
    let source: MovieTasteSource?
}

/// One window, one current read. No observer retains the model. The raw
/// arrays use copy-on-write and only the recommendation row resolves votes.
@MainActor
final class MovieSearchDiscoveryBinding {
    weak var collection: MovieSearchCollection?
    private let defaults: UserDefaults
    private var prepared: (key: MovieSearchReadKey, task: Task<MovieSearchDiscoveryRead, Never>)?

    init(collection: MovieSearchCollection, defaults: UserDefaults) {
        self.collection = collection
        self.defaults = defaults
    }

    func filtersAreCurrent(_ key: MovieSearchReadKey) -> Bool {
        guard let collection else { return false }
        return collection.currentContext == key.context
            && collection.discoveryReader.movieVersion == key.movies
            && collection.discoveryPreferences(defaults: defaults) == key.preferences
    }

    func permitsClub(_ key: MovieSearchReadKey) -> Bool {
        guard let reader = collection?.discoveryReader else { return false }
        return (!reader.requiresActiveStores || key.scope != nil) && isCurrent(key)
    }

    func isCurrent(_ key: MovieSearchReadKey) -> Bool {
        guard filtersAreCurrent(key), let reader = collection?.discoveryReader,
              reader.posted == nil, reader.memberVersion == key.members else { return false }
        return reader.capture(context: key.context)?.scope == key.scope
    }

    func latest(for context: MovieRatingWriteContext) async -> MovieSearchDiscoveryRead? {
        guard let collection else { return nil }
        let reader = collection.discoveryReader
        while !Task.isCancelled, collection.currentContext == context {
            if let posted = reader.posted {
                await posted.value
                continue
            }
            let source = reader.capture(context: context)
            let preferences = collection.discoveryPreferences(defaults: defaults)
            let key = MovieSearchReadKey(context: context, movies: reader.movieVersion,
                members: reader.memberVersion, scope: source?.scope, preferences: preferences)
            let operation: Task<MovieSearchDiscoveryRead, Never>
            if let prepared, prepared.key == key {
                operation = prepared.task
            } else {
                let watched = collection.watched
                let backlog = collection.backlog
                operation = Task.detached(priority: .userInitiated) {
                    let request = MovieSearchDiscoveryInput.request(watched: watched, backlog: backlog,
                        region: preferences.region, providers: preferences.providers)
                    return MovieSearchDiscoveryRead(key: key, input: MovieSearchDiscoveryInput(request: request),
                                                    request: request, source: source)
                }
                prepared = (key, operation)
            }
            let read = await operation.value
            if !Task.isCancelled, isCurrent(read.key) { return read }
        }
        return nil
    }
}
