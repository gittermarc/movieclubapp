import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct ContentMovieSortingSnapshotTests {
    @Test func tiedMatchesUseTheChosenBacklogOrderAndTurningOffRestoresIt() {
        typealias Example = ContentBacklogClubExample
        let neutral = Example.film(23, "A")
        let earlier = Example.film(21, "B", genre: 28)
        let later = Example.film(22, "C", genre: 28)
        let source = [earlier, neutral, later]
        let ranked = Example.build(source, sort: .addedNewest)
        let restored = Example.build(source, enabled: false, sort: .addedNewest)
        let byTitle = Example.build(source, sort: .titleAZ)
        #expect(ranked.backlogItems.map(\.movieId) == [later.id, earlier.id, neutral.id])
        #expect(restored.backlogItems.map(\.movieId) == [neutral.id, later.id, earlier.id])
        #expect(restored.backlogItems.allSatisfy { $0.clubMatch == nil })
        #expect(!restored.backlogHasEvidence)
        #expect(byTitle.backlogItems.map(\.movieId) == [earlier.id, later.id, neutral.id])
        #expect(ranked.watchedItems.map(\.movieId) == restored.watchedItems.map(\.movieId))
        #expect(ranked.watchedItems.allSatisfy { $0.clubMatch == nil })
        #expect(source.map(\.id) == [earlier.id, neutral.id, later.id])
    }

    @Test func snapshotKeepsWatchedAndBacklogSortChoicesIndependent() {
        let watched = [movie(title: "A", date: 20), movie(title: "B", date: 10)]
        let backlog = [movie(title: "C", date: 10), movie(title: "D", date: 20)]
        let snapshot = build(inputs(watched: watched, backlog: backlog,
                                    watchedSort: .dateOldest, backlogSort: .addedNewest))
        #expect(snapshot.watchedItems.map(\.movie.title) == ["B", "A"])
        #expect(snapshot.backlogItems.map(\.movie.title) == ["D", "C"])

        let changed = build(inputs(watched: watched, backlog: backlog,
                                   watchedSort: .titleAZ, backlogSort: .addedOldest))
        #expect(changed.watchedItems.map(\.movie.title) == ["A", "B"])
        #expect(changed.backlogItems.map(\.movie.title) == ["C", "D"])
    }

    @Test func addedAtOnlyChangeInvalidatesSignatureAndReordersSnapshot() async throws {
        let first = movie(title: "A", date: 10)
        let second = movie(title: "B", date: 20)
        var changedFirst = first
        changedFirst.addedAt = Date(timeIntervalSince1970: 30)
        let original = inputs(backlog: [first, second])
        let changed = inputs(backlog: [changedFirst, second])
        #expect(ContentMovieItemsInputSignature(inputs: original) !=
                ContentMovieItemsInputSignature(inputs: changed))

        let model = ContentMovieItemsModel()
        model.update(original)
        try await waitUntil { !model.isBuilding }
        #expect(model.backlogItems.map(\.movie.title) == ["B", "A"])
        #expect(model.update(changed))
        try await waitUntil { !model.isBuilding }
        #expect(model.backlogItems.map(\.movie.title) == ["A", "B"])
        #expect(model.backlogItems.first?.movie.addedAt == changedFirst.addedAt)
    }

    @Test func changingOnlyBacklogSortInvalidatesSignatureAndLeavesWatchedOrderAlone() async throws {
        let source = [movie(title: "B", date: 20), movie(title: "A", date: 10)]
        let newest = inputs(watched: source, backlog: source, backlogSort: .addedNewest)
        let oldest = inputs(watched: source, backlog: source, backlogSort: .addedOldest)
        #expect(ContentMovieItemsInputSignature(inputs: newest) !=
                ContentMovieItemsInputSignature(inputs: oldest))

        let model = ContentMovieItemsModel()
        model.update(newest)
        try await waitUntil { !model.isBuilding }
        #expect(model.isCurrent(query: newest.querySignature))
        #expect(!model.isCurrent(query: oldest.querySignature))
        #expect(model.watchedItems.map(\.movie.title) == ["B", "A"])
        #expect(model.backlogItems.map(\.movie.title) == ["B", "A"])
        model.update(oldest)
        try await waitUntil { !model.isBuilding }
        #expect(model.isCurrent(query: oldest.querySignature))
        #expect(!model.isCurrent(query: newest.querySignature))
        #expect(model.watchedItems.map(\.movie.title) == ["B", "A"])
        #expect(model.backlogItems.map(\.movie.title) == ["A", "B"])
    }

    @Test func queryGateRejectsChangedSearchAndPersonBeforeAnUpdateStarts() async throws {
        let source = [movie(title: "Arrival", date: 20)]
        let original = inputs(backlog: source)
        let model = ContentMovieItemsModel()
        model.update(original)
        try await waitUntil { !model.isBuilding }
        #expect(model.isCurrent(query: original.querySignature))
        let searched = ContentMovieItemsModel.Inputs(
            watchedMovies: [], backlogMovies: source, watchedSearchText: "",
            backlogSearchText: "other", filterByUser: nil, sort: .dateNewest,
            ratingDisplayMode: .ratingAverage, showTMDbRatingsInLists: false
        )
        let personFiltered = ContentMovieItemsModel.Inputs(
            watchedMovies: [], backlogMovies: source, watchedSearchText: "",
            backlogSearchText: "", filterByUser: User(name: "Marc"), sort: .dateNewest,
            ratingDisplayMode: .ratingAverage, showTMDbRatingsInLists: false
        )
        #expect(!model.isCurrent(query: searched.querySignature))
        #expect(!model.isCurrent(query: personFiltered.querySignature))
        #expect(!model.isCurrent(query: inputs(backlog: []).querySignature))
        #expect(!model.isCurrent(query: inputs(
            backlog: source + [movie(title: "Another", date: 30)]
        ).querySignature))
        #expect(!model.isBuilding)
    }

    @Test func delayedPreviousSortCannotReplaceTheNewSelection() async throws {
        let source = [movie(title: "B", date: 20), movie(title: "A", date: 10)]
        let gate = SnapshotBuildTestGate()
        defer { gate.release() }
        let model = ContentMovieItemsModel(snapshotBuilder: { input, cache in
            await gate.holdFirstBuild()
            return ContentMovieItemsSnapshotBuilder.build(
                input: .init(
                    watchedMovies: input.watchedMovies, backlogMovies: input.backlogMovies,
                    watchedSearchText: input.watchedSearchText, backlogSearchText: input.backlogSearchText,
                    filterByUser: input.filterByUser, sort: input.sort,
                    ratingDisplayMode: input.ratingDisplayMode,
                    showTMDbRatingsInLists: input.showTMDbRatingsInLists,
                    personalContext: input.personalContext, personalFilter: input.personalFilter,
                    backlogSort: input.backlogSort
                ), searchIndex: cache
            )
        })
        model.update(inputs(backlog: source, backlogSort: .addedNewest))
        try await waitUntil { gate.isHolding }
        model.update(inputs(backlog: source, backlogSort: .addedOldest))
        try await waitUntil { !model.isBuilding }
        #expect(model.backlogItems.map(\.movie.title) == ["A", "B"])
        gate.release()
        try await waitUntil { gate.hasFinished }
        for _ in 0..<5 { await Task.yield() }
        #expect(model.backlogItems.map(\.movie.title) == ["A", "B"])
    }

    private func movie(title: String, date: TimeInterval) -> Movie {
        Movie(title: title, year: "2026", watchedDate: Date(timeIntervalSince1970: date),
              addedAt: Date(timeIntervalSince1970: date))
    }

    private func inputs(
        watched: [Movie] = [], backlog: [Movie], watchedSort: MovieSortOption = .dateNewest,
        backlogSort: MovieSortOption = .addedNewest
    ) -> ContentMovieItemsModel.Inputs {
        .init(watchedMovies: watched, backlogMovies: backlog, watchedSearchText: "",
              backlogSearchText: "", filterByUser: nil, sort: watchedSort,
              ratingDisplayMode: .ratingAverage, showTMDbRatingsInLists: false,
              backlogSort: backlogSort)
    }

    private func build(_ input: ContentMovieItemsModel.Inputs) -> ContentMovieItemsSnapshot {
        ContentMovieItemsSnapshotBuilder.build(
            input: .init(
                watchedMovies: input.watchedMovies, backlogMovies: input.backlogMovies,
                watchedSearchText: input.watchedSearchText, backlogSearchText: input.backlogSearchText,
                filterByUser: input.filterByUser, sort: input.sort,
                ratingDisplayMode: input.ratingDisplayMode,
                showTMDbRatingsInLists: input.showTMDbRatingsInLists,
                backlogSort: input.backlogSort
            ), searchIndex: MovieSearchIndexCache()
        )
    }

    private func waitUntil(_ predicate: @MainActor () -> Bool) async throws {
        for _ in 0..<500 {
            if predicate() { return }
            try await Task.sleep(nanoseconds: 10_000_000)
        }
        Issue.record("The detached sorting snapshot did not finish in time.")
        throw SnapshotBuildTestGate.Timeout.wait
    }
}

