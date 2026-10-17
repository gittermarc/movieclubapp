import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct ContentPersonalRatingModelTests {
    @Test func profileChangeWithoutMovieChangesRebuildsAndHidesPreviousPersonalResults() async throws {
        let marc = User(name: "Marc")
        let anna = User(name: "Anna")
        let activation = UUID()
        let movie = Movie(
            title: "Arrival", year: "2016",
            ratings: [Rating(reviewerId: marc.id, reviewerName: marc.name, scores: [:])]
        )
        let marcContext = context(selected: marc, members: [marc, anna], activation: activation)
        let annaContext = context(selected: anna, members: [marc, anna], activation: activation)
        let model = ContentMovieItemsModel()
        model.update(inputs(movie: movie, context: annaContext))
        try await waitUntil { !model.isBuilding }
        #expect(model.watchedItems.map(\.movieId) == [movie.id])
        #expect(model.watchedItems.first?.ownRatingStatus == .missing)
        #expect(model.isCurrent(personalContext: annaContext, personalFilter: .missingOwnRating))

        // The read-side check protects the frame before the lifecycle update runs.
        #expect(!model.isCurrent(personalContext: marcContext, personalFilter: .missingOwnRating))
        #expect(model.watchedItems(for: marcContext, filter: .missingOwnRating).isEmpty)
        let didStart = model.update(inputs(movie: movie, context: marcContext))
        try await waitUntil { !model.isBuilding }

        #expect(didStart)
        #expect(model.isCurrent(personalContext: marcContext, personalFilter: .missingOwnRating))
        #expect(model.watchedItems.isEmpty)
    }

    @Test func nameMembershipAndActivationChangesAreRelevantWithoutChangingMovieArrays() {
        let marc = User(name: "Marc")
        let renamed = User(id: marc.id, name: "Markus")
        let namesake = User(name: "Marc")
        let movie = Movie(title: "Arrival", year: "2016")
        let activation = UUID()
        let original = ContentMovieItemsInputSignature(inputs: inputs(
            movie: movie, context: context(selected: marc, members: [marc], activation: activation)
        ))
        let variants = [
            context(selected: marc, members: [renamed], activation: activation),
            context(selected: marc, members: [marc, namesake], activation: activation),
            context(selected: nil, members: [marc], activation: activation),
            context(selected: marc, members: [marc], activation: UUID()),
            context(selected: marc, members: [marc], activation: activation, group: "different")
        ]

        for changed in variants {
            #expect(ContentMovieItemsInputSignature(inputs: inputs(movie: movie, context: changed)) != original)
        }
    }

    @Test(arguments: [false, true])
    func delayedSnapshotFromPreviousProfileOrGroupNeverReplacesCurrentContext(switchGroup: Bool) async throws {
        let marc = User(name: "Marc")
        let anna = User(name: "Anna")
        let activation = UUID()
        let movie = Movie(
            title: "Arrival", year: "2016",
            ratings: [Rating(reviewerId: marc.id, reviewerName: marc.name, scores: [:])]
        )
        let marcContext = context(selected: marc, members: [marc, anna], activation: activation)
        let annaContext = context(
            selected: anna, members: [marc, anna],
            activation: switchGroup ? UUID() : activation, group: switchGroup ? "new-group" : nil
        )
        let heldBuild = PersonalRatingSnapshotGate()
        defer { heldBuild.release() }
        let model = ContentMovieItemsModel(snapshotBuilder: { input, cache in
            heldBuild.holdFirstBuild()
            return ContentMovieItemsSnapshotBuilder.build(
                input: .init(
                    watchedMovies: input.watchedMovies, backlogMovies: input.backlogMovies,
                    watchedSearchText: input.watchedSearchText, backlogSearchText: input.backlogSearchText,
                    filterByUser: input.filterByUser, sort: input.sort,
                    ratingDisplayMode: input.ratingDisplayMode,
                    showTMDbRatingsInLists: input.showTMDbRatingsInLists,
                    personalContext: input.personalContext, personalFilter: input.personalFilter
                ), searchIndex: cache
            )
        })
        model.update(inputs(movie: movie, context: marcContext))
        try await waitUntil { heldBuild.isHolding }

        model.update(inputs(movie: movie, context: annaContext))
        try await waitUntil { !model.isBuilding }
        #expect(model.watchedItems.map(\.movieId) == [movie.id])
        #expect(model.watchedItems.first?.ownRatingStatus == .missing)
        heldBuild.release()
        try await waitUntil { heldBuild.hasFinished }
        for _ in 0..<5 { await Task.yield() }

        #expect(model.isCurrent(personalContext: annaContext, personalFilter: .missingOwnRating))
        #expect(!model.isCurrent(personalContext: marcContext, personalFilter: .missingOwnRating))
        #expect(model.watchedItems.map(\.movieId) == [movie.id])
        #expect(model.watchedItems.first?.ownRatingStatus == .missing)
    }

    private func context(
        selected: User?, members: [User], activation: UUID, group: String? = nil
    ) -> ContentPersonalRatingContext {
        ContentPersonalRatingContext(
            groupId: group, userGroupId: group, selectedUser: selected, members: members,
            writeContext: .init(groupId: group, activationID: activation)
        )
    }

    private func inputs(movie: Movie, context: ContentPersonalRatingContext) -> ContentMovieItemsModel.Inputs {
        ContentMovieItemsModel.Inputs(
            watchedMovies: [movie], backlogMovies: [], watchedSearchText: "", backlogSearchText: "",
            filterByUser: nil, sort: .titleAZ, ratingDisplayMode: .ratingAverage,
            showTMDbRatingsInLists: false, personalContext: context, personalFilter: .missingOwnRating
        )
    }

    private func waitUntil(_ predicate: @MainActor () -> Bool) async throws {
        for _ in 0..<500 {
            if predicate() { return }
            try await Task.sleep(nanoseconds: 10_000_000)
        }
        Issue.record("The asynchronous movie snapshot did not reach the expected state.")
        throw PersonalRatingSnapshotGate.Timeout.wait
    }
}

nonisolated private final class PersonalRatingSnapshotGate: @unchecked Sendable {
    nonisolated enum Timeout: Error { case wait }
    private let condition = NSCondition()
    private var started = false
    private var released = false
    private var finished = false

    var isHolding: Bool {
        condition.lock()
        defer { condition.unlock() }
        return started && !released
    }

    var hasFinished: Bool {
        condition.lock()
        defer { condition.unlock() }
        return finished
    }

    func holdFirstBuild() {
        condition.lock()
        defer { condition.unlock() }
        guard !started else { return }
        started = true
        while !released { condition.wait() }
        finished = true
    }

    func release() {
        condition.lock()
        released = true
        condition.broadcast()
        condition.unlock()
    }
}
