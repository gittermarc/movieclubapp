import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct ContentActivityContextTests {
    @Test func contextReadsHideOldProfileAndActivationBeforeAnotherUpdate() async throws {
        let member = User(name: "Marc")
        let first = context(member: member)
        let live = ActivityLiveContext(value: first)
        let model = ContentActivityPreviewModel(currentContext: { live.value })
        model.update(input(context: first))
        try await dataSafetyEventually("Activity did not publish.") { !model.isBuilding }
        #expect(model.snapshot(for: first)?.allItems.count == 1)

        let second = context(member: User(name: "Michi"), activation: first.writeContext.activationID)
        live.value = second
        #expect(model.snapshot(for: first) == nil)
        #expect(model.snapshot(for: second) == nil)

        // A → B → A creates a new activation, even with identical profile/data.
        let reactivated = context(member: member)
        live.value = reactivated
        #expect(model.snapshot(for: first) == nil)
        #expect(model.snapshot(for: reactivated) == nil)
        model.update(input(context: reactivated))
        try await dataSafetyEventually("Reactivated activity did not publish.") { !model.isBuilding }
        #expect(model.snapshot(for: reactivated)?.items.count == 1)
    }

    @Test func liveContextRejectsBuildBeforeObserverSchedulesReplacement() async throws {
        let first = context(member: User(name: "Marc"))
        let live = ActivityLiveContext(value: first)
        let gate = SnapshotBuildTestGate()
        let snapshot = ContentActivityPreviewSnapshotBuilder.build(input: .init(
            watchedMovies: input(context: first).watchedMovies, backlogMovies: [],
            movieNightEvents: [], ratingDisplayMode: .ratingAverage
        ))
        let model = ContentActivityPreviewModel(snapshotBuilder: { _ in
            await gate.wait()
            return snapshot
        }, currentContext: { live.value })
        let heldBuild = model.update(input(context: first))
        do {
            try await dataSafetyEventually("Held activity did not start.") { gate.hasStarted }
            live.value = context(member: User(name: "Other"))
            gate.release()
            await heldBuild?.value
            #expect(model.allItems.isEmpty)
            #expect(model.snapshot(for: first) == nil)
            #expect(model.snapshot(for: live.value) == nil)
        } catch {
            gate.release()
            throw error
        }
    }

    @Test func latestContextWinsAfterCancelledOldBuildReturns() async throws {
        let first = context(member: User(name: "Marc"))
        let second = context(member: User(name: "Michi"))
        let live = ActivityLiveContext(value: first)
        let gate = SnapshotBuildTestGate()
        let model = ContentActivityPreviewModel(snapshotBuilder: { inputs in
            if inputs.personalContext == first { await gate.wait() }
            return ContentActivityPreviewSnapshotBuilder.build(input: .init(
                watchedMovies: inputs.watchedMovies, backlogMovies: [],
                movieNightEvents: [], ratingDisplayMode: inputs.ratingDisplayMode
            ))
        }, currentContext: { live.value })
        let oldBuild = model.update(input(context: first, title: "Old"))
        do {
            try await dataSafetyEventually("Old activity did not start.") { gate.hasStarted }
            live.value = second
            model.update(input(context: second, title: "Current"))
            try await dataSafetyEventually("New activity did not publish.") { !model.isBuilding }
            gate.release()
            await oldBuild?.value
            #expect(model.snapshot(for: first) == nil)
            #expect(model.snapshot(for: second)?.allItems.first?.movieEvent?.movieTitle == "Current")
        } catch {
            gate.release()
            throw error
        }
    }

    @Test func sharedProjectionHasThreePreviewItemsAndUnboundedFeedWithoutViewedWrites() async throws {
        let suite = try TestUserDefaultsSuite(prefix: "activity-read-only")
        let personal = context(member: User(name: "Marc"))
        GroupActivitySessionStateStore.registerAppLaunch(now: .distantPast, defaults: suite.defaults)
        let before = suite.defaults.persistentDomain(forName: suite.suiteName)
        let movies = (0..<24).map { index in
            Movie(title: "Film \(index)", year: "2026", addedAt: Date(timeIntervalSince1970: Double(index)))
        }
        let model = ContentActivityPreviewModel()
        model.update(.init(watchedMovies: movies, backlogMovies: [], movieNightEvents: [],
                           ratingDisplayMode: .ratingAverage, personalContext: personal))
        try await dataSafetyEventually("Activity did not complete.") { !model.isBuilding }
        let shared = try #require(model.snapshot(for: personal))
        #expect(shared.items.count == 3)
        #expect(shared.allItems.count == 24)
        #expect(shared.items.map(\.id) == Array(shared.allItems.prefix(3)).map(\.id))
        _ = ContentActivityPreviewSnapshotBuilder.newEventsCount(
            in: shared.allItems, currentUserId: personal.selectedUser?.id,
            currentUserName: personal.selectedUser?.name, unseenThreshold: .distantPast
        )
        #expect(GroupActivitySessionStateStore.lastViewedAt(
            groupId: personal.groupId, userId: personal.selectedUser?.id,
            userName: personal.selectedUser?.name, defaults: suite.defaults
        ) == nil)
        #expect(NSDictionary(dictionary: suite.defaults.persistentDomain(forName: suite.suiteName) ?? [:])
            .isEqual(to: before ?? [:]))
    }

    private func context(member: User, activation: UUID = UUID()) -> ContentPersonalRatingContext {
        .init(groupId: "club", userGroupId: "club", selectedUser: member, members: [member],
              writeContext: .init(groupId: "club", activationID: activation))
    }

    private func input(context: ContentPersonalRatingContext, title: String = "Film") -> ContentActivityPreviewModel.Inputs {
        .init(watchedMovies: [Movie(title: title, year: "2026", addedAt: Date(timeIntervalSince1970: 1))],
              backlogMovies: [], movieNightEvents: [], ratingDisplayMode: .ratingAverage,
              personalContext: context)
    }
}

@MainActor
private final class ActivityLiveContext {
    var value: ContentPersonalRatingContext
    init(value: ContentPersonalRatingContext) { self.value = value }
}
