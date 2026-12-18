import Combine
import Foundation

nonisolated struct MovieSearchReadKey: Equatable, Sendable {
    let context: MovieRatingWriteContext
    let movies: UUID
    let members: UUID
    let scope: MovieTasteScope?
    let preferences: MovieSearchDiscoveryPreferences
    let perspective: MovieRecommendationPerspective
    let generation: UUID
    let profileActivationID: UUID
}

nonisolated struct MovieSearchDiscoveryRead: Sendable {
    let key: MovieSearchReadKey
    let input: MovieSearchDiscoveryInput
    let request: MovieDiscoveryRequest
    let source: MovieTasteSource?
    let personalInput: MovieTasteInput?

    var personalIssue: MoviePersonalRecommendationIssue? {
        guard key.perspective == .personal else { return nil }
        guard personalInput != nil else { return .missingProfile }
        return input.seedIDs.isEmpty ? .missingSeeds : nil
    }

    func rankingInput() -> MovieTasteInput? {
        key.perspective == .personal ? personalInput : source?.input()
    }
}

/// One window, one current read. No observer retains the model. The raw
/// arrays use copy-on-write and only the recommendation row resolves votes.
@MainActor
final class MovieSearchDiscoveryBinding {
    #if DEBUG && targetEnvironment(simulator)
    var measurement: DiscoveryMeasurementMeter?
    #endif
    weak var collection: MovieSearchCollection?
    let feedback: MovieFeedbackStore?
    private var feedbackObservation: AnyCancellable?
    private let defaults: UserDefaults
    private let perspectives: MovieSearchPerspectiveState
    private var prepared: (key: MovieSearchReadKey, task: Task<MovieSearchDiscoveryRead, Never>)?

    init(collection: MovieSearchCollection, defaults: UserDefaults, perspectives: MovieSearchPerspectiveState,
         feedback: MovieFeedbackStore?, reproject: @escaping @MainActor () -> Void) {
        self.collection = collection
        self.defaults = defaults
        self.perspectives = perspectives
        self.feedback = feedback
        // Published emits in willSet. Read the confirmed value next turn.
        // No changes here enter the public plan, loadRows or its retry policy.
        feedbackObservation = feedback?.$state.dropFirst().sink { [weak self] _ in
            Task { @MainActor [weak self] in
                guard self != nil else { return }
                reproject()
            }
        }
    }

    func forgetPreparedRead() {
        prepared?.task.cancel()
        prepared = nil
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

    /// A personal empty state contains no data. Even while the store is
    /// under repair the user must be able to leave this perspective.
    func permitsControls(_ read: MovieSearchDiscoveryRead) -> Bool {
        read.personalIssue == nil ? permitsClub(read.key) : isCurrent(read.key)
    }

    func isCurrent(_ key: MovieSearchReadKey) -> Bool {
        guard key.generation == perspectives.generation, key.perspective == perspectives.current,
              key.profileActivationID == perspectives.profile.activationID,
              filtersAreCurrent(key), let reader = collection?.discoveryReader,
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
                members: reader.memberVersion, scope: source?.scope, preferences: preferences,
                perspective: perspectives.current, generation: perspectives.generation,
                profileActivationID: perspectives.profile.activationID)
            let operation: Task<MovieSearchDiscoveryRead, Never>
            if let prepared, prepared.key == key {
                operation = prepared.task
            } else {
                let watched = collection.watched
                let backlog = collection.backlog
                let member = key.perspective == .personal ? perspectives.profile.memberID(for: context) : nil
                #if DEBUG && targetEnvironment(simulator)
                let meter = measurement
                #endif
                operation = Task.detached(priority: .userInitiated) {
                    #if DEBUG && targetEnvironment(simulator)
                    let start = meter?.mark()
                    defer { meter?.record("sourceMS", since: start) }
                    #endif
                    let personal = member.flatMap { source?.personalRecommendations(for: $0) }
                    // nil means the ordinary club builder. An explicit empty plan
                    // must never borrow a seed from someone else's ratings.
                    let plan: MovieDiscoverySeedPlan? = key.perspective == .personal
                        ? (personal?.plan ?? .empty) : nil
                    let request = MovieSearchDiscoveryInput.request(watched: watched, backlog: backlog,
                        region: preferences.region, providers: preferences.providers, seedPlan: plan)
                    return MovieSearchDiscoveryRead(key: key, input: MovieSearchDiscoveryInput(request: request),
                        request: request, source: key.perspective == .club ? source : nil,
                        personalInput: personal?.input)
                }
                prepared = (key, operation)
            }
            let read = await operation.value
            if !Task.isCancelled, isCurrent(read.key) { return read }
        }
        return nil
    }
}
