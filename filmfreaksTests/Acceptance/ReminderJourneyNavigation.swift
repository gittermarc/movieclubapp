import Foundation
import Testing
@testable import filmfreaks

extension ReminderJourneyFixture {
    func claim() throws -> AppPushInbox.Request {
        let claimed = try #require(inbox.claimForShell(windowID: windowID, isReady: true, nights: nights))
        session = inbox.reminderOpenings.session(for: claimed, movies: movies, users: users,
            nights: nights, owner: owner)
        if claimed.personalReminder != nil { try #require(session != nil) }
        return claimed
    }

    /// Called only after the initial handoff. Both later stages recheck the
    /// same inbox registry, just as a new editor can appear during a read.
    func navigate(_ claimed: AppPushInbox.Request) async throws {
        let completed = TestEventCounter()
        let coordinator = AppPushNavigationCoordinator()
        defer { coordinator.cancel() }
        failure = nil
        let services = AppPushNavigationServices.live(groupStore: groups,
            currentContext: { [movies] in movies.ratingWriteContext },
            refresh: { [process] in await process.refresh.request(reason: .push, context: $0) },
            onFailure: { _ in false })
        coordinator.start(request: claimed, initialContext: movies.ratingWriteContext,
            services: services, currentContext: { [movies] in movies.ratingWriteContext },
            protect: { [self] operation in
                let accepted = inbox.handoffForPush(request: claimed, windowID: windowID,
                    then: operation, onCancel: { Issue.record("Die Übergabe wurde abgebrochen.") })
                #expect(accepted)
            }, activate: { [self] target in
                navigation.activatePushGroup(target, movies: movies, users: users, groups: groups, session: session)
            }, complete: { [self] context, message in
                finish(claimed, context: context, message: message)
                completed.increment()
            }, admission: { [self] stage in
                guard claimed.personalReminder != nil else { return nil }
                guard let session else { return "Die persönliche Öffnung fehlt." }
                return session.check(stage)
            })
        try await completed.wait()
        await owner.reconciler.waitUntilIdle()
        #expect(completed.value == 1)
    }

    @discardableResult
    func activate(_ target: GroupContext) -> MovieRatingWriteContext {
        navigation.activatePushGroup(target, movies: movies, users: users, groups: groups, session: nil)
    }

    private func finish(_ claimed: AppPushInbox.Request, context: MovieRatingWriteContext?, message: String?) {
        defer { inbox.complete(requestID: claimed.id, windowID: windowID) }
        _ = navigation.finishPush(claimed, context: context, message: message,
            movies: movies, nights: nights, session: session)
        failure = navigation.feedbackMessage
    }
}
