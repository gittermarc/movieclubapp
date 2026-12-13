import Foundation
import Testing
import UserNotifications
@testable import filmfreaks

/// Seed only the library and roster. Keep the system response independent of
/// the process so a later callback can carry an obsolete, once-valid payload.
@MainActor
final class ReminderJourneyFixture {
    let resources = DataSafetyResources(component: "reminder-journey")
    let clock = AcceptanceJourneyClock()
    let client = MovieNightReminderSystemFake()
    let route = GroupDiscoveryTestFixtures.context()
    let member = User(id: UUID(), name: "Alex")
    let namesake = User(id: UUID(), name: "Alex")
    let watched: Movie
    let secondWatched: Movie
    let event: MovieNightEvent
    let request: MovieNightReminderRequest
    let response: UNNotificationRequest
    private(set) var process: ReminderJourneyProcess
    var session: MovieNightReminderOpeningSession!
    var opened: [UUID] { process.opened }
    var failure: String?

    var movies: MovieStore { process.movies }
    var users: UserStore { process.users }
    var nights: MovieNightStore { process.nights }
    var groups: CloudKitGroupStore { process.groups }
    var owner: MovieNightReminderProcessOwner { process.owner }
    var inbox: AppPushInbox { process.inbox }
    var windowID: UUID { process.windowID }
    var navigation: AppShellState { process.navigation }
    var group: String { route.id }
    var now: Date { clock.now }
    var key: MovieNightReminderKey { request.payload.key }

    init(loseAddAcknowledgement: Bool = false) async throws {
        try #require(!DataSafetyRuntime.allowsLiveServices)
        var first = Movie(title: "Erster Film", year: "2025")
        var second = Movie(title: "Zweiter Film", year: "2026")
        first.groupId = route.id
        second.groupId = route.id
        watched = first
        secondWatched = second
        let seed = resources.persistence
        try seed.saveMoviesImmediately([first, second], groupId: route.id)
        try seed.saveBacklogMoviesImmediately([], groupId: route.id)
        seed.saveUsers([member, namesake], groupId: route.id)
        seed.flushPendingWritesForTesting()
        let selection = AppLaunchSelection(persistence: seed, defaults: resources.defaults)
        selection.select(groupID: route.id, name: route.name)
        let app = try ReminderJourneyProcess(resources: resources, group: route, clock: clock, client: client)
        process = app
        client.loseAddAcknowledgement = loseAddAcknowledgement
        do {
            await app.nights.initialLoadTask?.value
            app.users.selectedUser = member
            let scheduled = try await app.scheduleEvent(group: route, member: member, now: clock.now)
            event = scheduled
            let accepted = try await app.chooseReminder(event: scheduled, member: member, client: client)
            request = accepted
            response = try MovieNightNotificationCodec.encode(accepted, now: clock.now)
            #expect(MovieNightNotificationCodec.decode(response).request == accepted)
        } catch {
            client.finishAdd()
            await app.drain()
            try? resources.dispose()
            throw error
        }
    }

    func tap() throws {
        try deliver(response, for: request)
    }

    func tapReplacement(_ replacement: MovieNightReminderRequest) throws {
        try #require(client.pendingValues[request.id]?.request == replacement)
        let accepted = try MovieNightNotificationCodec.encode(replacement, now: clock.now)
        try deliver(accepted, for: replacement)
    }

    private func deliver(_ response: UNNotificationRequest, for accepted: MovieNightReminderRequest) throws {
        clock.now = max(clock.now, accepted.fireDate)
        try #require(MovieNightNotificationCodec.decode(response).request == accepted)
        PushDeepLinkRouter.routeResponse(requestID: response.identifier, userInfo: response.content.userInfo,
            actionIdentifier: UNNotificationDefaultActionIdentifier, inbox: inbox)
    }

    func restart(earlyTap: Bool = false) async throws {
        await process.drain()
        let choices = try owner.preferences.snapshot()
        let sources = try owner.ledger.read()
        let receipts = try owner.openingReceipts.snapshot()
        let adds = client.addCount
        let previous = movies.ratingWriteContext
        clock.now = max(clock.now, request.fireDate)
        session = nil
        failure = nil
        process = try ReminderJourneyProcess(resources: resources, group: route, clock: clock, client: client)
        // Before the new owner's first async turn, read the very files the
        // previous process left behind. The elapsed lead also prevents re-adds.
        let loadedChoices = try owner.preferences.snapshot()
        let loadedSources = try owner.ledger.read()
        let loadedReceipts = try owner.openingReceipts.snapshot()
        #expect(loadedChoices == choices)
        #expect(loadedSources == sources)
        #expect(loadedReceipts == receipts)
        #expect(movies.ratingWriteContext != previous && movies.currentGroupId == group)
        #expect(users.selectedUser?.id == member.id)
        if earlyTap {
            try tap()
            let origin = try #require(inbox.nextRequest?.personalReminder)
            #expect(!nights.isLoaded)
            #expect(owner.openingCheck(origin) == .waitingForLocalStore)
            let premature = inbox.claimForShell(windowID: windowID, isReady: true, nights: nights)
            #expect(premature == nil)
            #expect(inbox.nextRequest?.personalReminder == origin)
            #expect(inbox.pendingCount == 1 && navigation.clubPath.isEmpty)
        }
        await nights.initialLoadTask?.value
        try #require(nights.isLoaded)
        if earlyTap {
            let beforeRelease = inbox.claimForShell(windowID: windowID, isReady: false, nights: nights)
            #expect(beforeRelease == nil && inbox.nextRequest?.personalReminder != nil)
        }
        #expect(users.activeRefreshContext == movies.ratingWriteContext)
        #expect(nights.activeContext == movies.ratingWriteContext)
        #expect(nights.events(for: group).map(\.id) == [event.id])
        await owner.reconciler.waitUntilIdle()
        #expect(client.addCount == adds)
        let afterStartup = try owner.openingReceipts.snapshot()
        #expect(afterStartup == receipts)
    }

    func cleanup() async {
        await process.drain()
        try? resources.dispose()
    }
}
