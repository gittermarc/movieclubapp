//
//  ContentActivityPreviewModel.swift
//  filmfreaks
//
//  Created by Marc Fechner on 24.02.26.
//

internal import SwiftUI
import Combine

/// Computes the group activity preview items outside of the SwiftUI render path.
///
/// `ContentView.body` re-renders for many reasons (search text, filters, view style, etc.).
/// Building activity items is comparatively expensive (iterate movies + ratings + sort).
/// This model caches the result and only recomputes when the relevant inputs change.
@MainActor
final class ContentActivityPreviewModel: ObservableObject {

    typealias Snapshot = ContentActivityPreviewSnapshot
    typealias SnapshotBuilder = @Sendable (Inputs) async -> Snapshot

    nonisolated struct Inputs: Sendable {
        let watchedMovies: [Movie]
        let backlogMovies: [Movie]
        let movieNightEvents: [MovieNightActivityEvent]
        let ratingDisplayMode: RatingDisplayMode
        let personalContext: ContentPersonalRatingContext?

        init(watchedMovies: [Movie], backlogMovies: [Movie],
             movieNightEvents: [MovieNightActivityEvent], ratingDisplayMode: RatingDisplayMode,
             personalContext: ContentPersonalRatingContext? = nil) {
            self.watchedMovies = watchedMovies
            self.backlogMovies = backlogMovies
            self.movieNightEvents = movieNightEvents
            self.ratingDisplayMode = ratingDisplayMode
            self.personalContext = personalContext
        }
    }

    @Published private(set) var items: [UnifiedGroupActivityEvent] = []
    @Published private(set) var allItems: [UnifiedGroupActivityEvent] = []
    @Published private(set) var isBuilding = false
    /// Published after both arrays are installed, so dependent projections can
    /// observe one settled source rather than the two @Published willSet events.
    @Published private(set) var revision = 0

    private let snapshotBuilder: SnapshotBuilder

    private var updateTask: Task<Void, Never>?
    private var buildGeneration: Int = 0
    private var lastInputs: Inputs?
    private var appliedContext: ContentPersonalRatingContext?
    private var sourceBinding: ContentActivitySourceBinding?
    private var currentContext: (@MainActor () -> ContentPersonalRatingContext)?

    init(snapshotBuilder: SnapshotBuilder? = nil,
         currentContext: (@MainActor () -> ContentPersonalRatingContext)? = nil) {
        self.currentContext = currentContext
        self.snapshotBuilder = snapshotBuilder ?? { inputs in
            ContentActivityPreviewSnapshotBuilder.build(
                input: .init(
                    watchedMovies: inputs.watchedMovies,
                    backlogMovies: inputs.backlogMovies,
                    movieNightEvents: inputs.movieNightEvents,
                    ratingDisplayMode: inputs.ratingDisplayMode
                )
            )
        }
    }

    func update(
        movieStore: MovieStore,
        movieNightStore: MovieNightStore,
        currentGroupId: String,
        ratingDisplayMode: RatingDisplayMode
    ) {
        update(
            watchedMovies: movieStore.movies,
            backlogMovies: movieStore.backlogMovies,
            movieNightEvents: currentGroupId.isEmpty
                ? []
                : (movieNightStore.activityByGroup[currentGroupId] ?? []),
            ratingDisplayMode: ratingDisplayMode
        )
    }

    func update(
        watchedMovies: [Movie],
        backlogMovies: [Movie],
        movieNightEvents: [MovieNightActivityEvent],
        ratingDisplayMode: RatingDisplayMode
    ) {
        update(
            Inputs(
                watchedMovies: watchedMovies,
                backlogMovies: backlogMovies,
                movieNightEvents: movieNightEvents,
                ratingDisplayMode: ratingDisplayMode
            )
        )
    }

    @discardableResult
    func update(_ inputs: Inputs) -> Task<Void, Never>? {
        guard shouldScheduleUpdate(for: inputs) else { return updateTask }

        if appliedContext != inputs.personalContext {
            items = []
            allItems = []
            appliedContext = nil
            revision += 1
        }
        isBuilding = true

        buildGeneration += 1
        let generation = buildGeneration
        let snapshotBuilder = self.snapshotBuilder

        updateTask?.cancel()
        updateTask = Task { [weak self, inputs, generation, snapshotBuilder] in
            guard !Task.isCancelled else { return }

            let snapshot = await Task.detached(priority: .userInitiated) {
                await snapshotBuilder(inputs)
            }.value

            guard !Task.isCancelled else { return }

            self?.apply(snapshot: snapshot, for: generation, inputs: inputs)
        }
        return updateTask
    }

    /// Shared by the Club preview, indicator and complete feed. Reading this
    /// never marks activity viewed, refreshes the network or changes domain data.
    func snapshot(for context: ContentPersonalRatingContext) -> Snapshot? {
        guard appliedContext == context,
              currentContext.map({ $0() == context }) ?? true else { return nil }
        return Snapshot(items: items, allItems: allItems)
    }

    func bind(movieStore: MovieStore, movieNightStore: MovieNightStore,
              userStore: UserStore, displaySettings: DisplaySettings) {
        guard sourceBinding?.matches(movieStore: movieStore, movieNightStore: movieNightStore,
                                     userStore: userStore, displaySettings: displaySettings) != true else { return }
        let binding = ContentActivitySourceBinding(
            movieStore: movieStore, movieNightStore: movieNightStore,
            userStore: userStore, displaySettings: displaySettings,
            onChange: { [weak self] inputs in self?.update(inputs) }
        )
        sourceBinding = binding
        currentContext = { [weak binding] in binding?.personalContext ?? .unavailable }
        binding.refresh()
    }

    private func shouldScheduleUpdate(for inputs: Inputs) -> Bool {
        if let lastInputs, inputs.isEquivalent(to: lastInputs) {
            return false
        }

        lastInputs = inputs
        return true
    }

    private func apply(snapshot: Snapshot, for generation: Int, inputs: Inputs) {
        guard buildGeneration == generation,
              currentContext.map({ $0() == inputs.personalContext }) ?? true else { return }
        appliedContext = inputs.personalContext
        items = snapshot.items
        allItems = snapshot.allItems
        isBuilding = false
        revision += 1
    }
}

private extension ContentActivityPreviewModel.Inputs {
    func isEquivalent(to other: Self) -> Bool {
        watchedMovies == other.watchedMovies
            && backlogMovies == other.backlogMovies
            && movieNightEvents == other.movieNightEvents
            && ratingDisplayMode.rawValue == other.ratingDisplayMode.rawValue
            && personalContext == other.personalContext
    }
}
