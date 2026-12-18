import Foundation
import Testing
@testable import filmfreaks

extension ContentMovieItemsModelTests {
    func capturedInputs(_ movies: MovieStore, _ users: UserStore,
                        enabled: Bool = true) -> ContentMovieItemsModel.Inputs {
        let context = ContentPersonalRatingContext(
            groupId: movies.currentGroupId, userGroupId: users.currentGroupId, selectedUser: users.selectedUser,
            members: users.users, writeContext: movies.ratingWriteContext
        )
        return .init(
            watchedMovies: movies.movies, backlogMovies: movies.backlogMovies,
            watchedSearchText: "", backlogSearchText: "", filterByUser: nil, sort: .dateNewest,
            ratingDisplayMode: .ratingAverage, showTMDbRatingsInLists: false,
            personalContext: context, backlogSort: .titleAZ,
            backlogTaste: enabled ? ContentBacklogTaste.capture(movies: movies, users: users) : nil
        )
    }

    @Test func aSameSizeStorePublicationLocksReasonsBeforeTheViewRefresh() async throws {
        let rig = try MovieFeedbackTestRig(groupID: Club.group)
        defer { rig.dispose() }
        rig.movies.movies = watchedExamples
        rig.movies.backlogMovies = backlogExamples
        let model = ContentMovieItemsModel(searchIndex: backlogIndex())
        let previous = capturedInputs(rig.movies, rig.users)
        model.update(previous)
        try await waitForUpdate(model)
        #expect(model.backlogItems(for: previous).first?.clubMatch?.reason != nil)
        // A new publication alone blocks a read until the actual facts are
        // compared. Identical facts can reuse the completed snapshot.
        rig.movies.backlogMovies = previous.backlogMovies
        let equivalent = capturedInputs(rig.movies, rig.users)
        #expect(previous.querySignature != equivalent.querySignature)
        #expect(model.backlogItems(for: equivalent).isEmpty)
        let rebuilt = model.update(equivalent)
        #expect(!rebuilt)
        #expect(model.backlogItems(for: equivalent).first?.clubMatch?.reason != nil)
        try #require(rig.movies.movies.first?.ratings.count == 2)
        rig.movies.movies[0].ratings[1].updatedAt = Club.date.addingTimeInterval(1)
        let current = capturedInputs(rig.movies, rig.users)
        #expect(equivalent.querySignature != current.querySignature)
        #expect(!model.isCurrent(query: current.querySignature))
        #expect(model.backlogItems(for: current).isEmpty)
        model.update(current)
        try await waitForUpdate(model)
        #expect(!model.backlogHasEvidence)
        #expect(model.backlogItems(for: current).map(\.id) == [Club.id(21), Club.id(22)])
        #expect(model.backlogItems(for: current).allSatisfy { $0.clubMatch == nil })
    }

    nonisolated enum SupersedingAction: CaseIterable, Equatable, Sendable {
        case disable, transfer, groupRoundTrip
    }

    @Test(arguments: SupersedingAction.allCases)
    func aHeldClubSnapshotCannotReappearAfter(_ action: SupersedingAction) async throws {
        let rig = try MovieFeedbackTestRig(groupID: Club.group)
        defer { rig.dispose() }
        rig.movies.movies = watchedExamples
        rig.movies.backlogMovies = backlogExamples
        let gate = SnapshotBuildTestGate()
        defer { gate.release() }
        let builds = TestEventCounter()
        let model = ContentMovieItemsModel(searchIndex: backlogIndex(), snapshotBuilder: { input, index in
            let result = ContentMovieItemsSnapshotBuilder.build(
                input: .init(
                    watchedMovies: input.watchedMovies, backlogMovies: input.backlogMovies,
                    watchedSearchText: input.watchedSearchText, backlogSearchText: input.backlogSearchText,
                    filterByUser: input.filterByUser, sort: input.sort,
                    ratingDisplayMode: input.ratingDisplayMode,
                    showTMDbRatingsInLists: input.showTMDbRatingsInLists,
                    personalContext: input.personalContext, personalFilter: input.personalFilter,
                    backlogSort: input.backlogSort, backlogTaste: input.backlogTaste
                ), searchIndex: index
            )
            builds.increment()
            await gate.holdFirstBuild()
            return result
        })
        let original = capturedInputs(rig.movies, rig.users)
        model.update(original)
        try await dataSafetyEventually("Wait until the first club result is held.") { gate.isHolding }
        let expected: [UUID]
        switch action {
        case .disable:
            expected = [Club.id(21), Club.id(22)]
        case .transfer:
            let moved = rig.movies.addMovie(backlogExamples[1], to: .watched, selectedUser: rig.users.selectedUser)
            try #require(moved?.didInsert == true)
            #expect(rig.movies.movies.last?.id == Club.id(22))
            expected = [Club.id(21)]
        case .groupRoundTrip:
            rig.activate("kino-west")
            model.update(capturedInputs(rig.movies, rig.users))
            try await waitForUpdate(model)
            #expect(model.backlogItems.isEmpty)
            rig.activate(Club.group)
            rig.movies.movies = watchedExamples
            rig.movies.backlogMovies = backlogExamples
            #expect(rig.movies.ratingWriteContext != original.personalContext.writeContext)
            expected = [Club.id(22), Club.id(21)]
        }
        let latest = capturedInputs(rig.movies, rig.users, enabled: action != .disable)
        model.update(latest)
        try await waitForUpdate(model)
        #expect(model.backlogItems(for: latest).map(\.id) == expected)
        gate.release()
        try await dataSafetyEventually("Deliver the obsolete snapshot after the new one.") { gate.hasFinished }
        #expect(model.isCurrent(query: latest.querySignature))
        #expect(!model.isCurrent(query: original.querySignature))
        #expect(model.backlogItems(for: original).isEmpty)
        #expect(model.backlogItems(for: latest).map(\.id) == expected)
        #expect(model.backlogHasEvidence == (action == .groupRoundTrip))
        #expect(builds.value == (action == .groupRoundTrip ? 3 : 2))
    }
}
