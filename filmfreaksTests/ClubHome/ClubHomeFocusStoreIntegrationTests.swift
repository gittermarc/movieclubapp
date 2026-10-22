import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct ClubHomeFocusStoreIntegrationTests {
    @Test func boundStoresReprojectOnlyAtStartMidnightAndExpiryWithoutWritingOrReadingTheNetwork() async throws {
        let fixture = try ClubHomeFocusStoreFixture()
        defer { fixture.cleanup() }
        try await fixture.prepare()
        let originalMovies = fixture.movies.movies
        let originalBacklog = fixture.movies.backlogMovies
        let originalEvents = fixture.nights.eventsByGroup
        let originalResponses = fixture.nights.responsesByGroup
        fixture.resources.persistence.flushPendingWritesForTesting()
        let originalFiles = try files(in: fixture.resources.rootURL)
        let originalDefaults = NSDictionary(dictionary:
            fixture.resources.defaults.persistentDomain(forName: fixture.resources.suiteName) ?? [:])
        let context = try #require(fixture.home.snapshot?.context)
        let request = ClubHomeActionRequest(context: context, action: .movieNight(eventID: fixture.eventID))
        #expect(fixture.home.snapshot?.pendingResponseCount == 2)
        #expect(fixture.boundary.intervals == [1])

        fixture.clock.now = fixture.start.addingTimeInterval(0.001)
        fixture.boundary.releaseNext()
        try await fixture.settled()
        #expect(fixture.home.snapshot?.nextMovieNight?.event.id == fixture.eventID)
        #expect(fixture.home.snapshot?.nextMovieNight?.timing.hasReachedStart == true)
        #expect(fixture.home.snapshot?.pendingResponseEventIDs == [fixture.futureID])
        let resolution = ClubHomeActionResolver.resolve(request, input: fixture.home.inputProvider?())
        #expect(resolution == .navigate(.movieNight(fixture.eventID)))
        let navigation = AppShellState()
        navigation.activate(context: context.writeContext)
        if case .navigate(let intent) = resolution {
            #expect(navigation.apply(intent, context: context.writeContext))
        }
        #expect(navigation.clubPath == [.movieNight(AppMovieNightSelection(eventID: fixture.eventID,
            context: context.writeContext))])
        let midnight = fixture.data.date(year: 2026, month: 10, day: 19)
        #expect(fixture.home.snapshot?.nextRefreshAt == midnight)

        fixture.clock.now = midnight
        fixture.boundary.releaseNext()
        try await fixture.settled()
        #expect(fixture.home.snapshot?.nextMovieNight?.timing.day == .earlierDay)
        #expect(fixture.home.snapshot?.nextRefreshAt == fixture.end)
        fixture.clock.now = fixture.end
        fixture.boundary.releaseNext()
        try await fixture.settled()
        #expect(fixture.home.snapshot?.nextMovieNight?.event.id == fixture.futureID)
        guard case .unavailable = ClubHomeActionResolver.resolve(request, input: fixture.home.inputProvider?()) else {
            Issue.record("Ein verspäteter Kartenauftrag muss am exakten Fokusende abgewiesen werden.")
            return
        }
        #expect(fixture.boundary.intervals.count == 4)
        #expect(fixture.movies.movies == originalMovies)
        #expect(fixture.movies.backlogMovies == originalBacklog)
        #expect(fixture.nights.eventsByGroup == originalEvents)
        #expect(fixture.nights.responsesByGroup == originalResponses)
        fixture.resources.persistence.flushPendingWritesForTesting()
        #expect(try files(in: fixture.resources.rootURL) == originalFiles)
        #expect(originalDefaults.isEqual(to:
            fixture.resources.defaults.persistentDomain(forName: fixture.resources.suiteName) ?? [:]))
        #expect(fixture.movieLoader.requestedGroups.isEmpty)
        #expect(fixture.ratingTransport.sent.isEmpty)
        #expect(fixture.goalsCloud.calls == 0)
    }

    @Test func originalBegunNightActionCannotSurviveRealProfileOrGroupRoundTrips() async throws {
        let fixture = try ClubHomeFocusStoreFixture()
        defer { fixture.cleanup() }
        fixture.clock.now = fixture.start.addingTimeInterval(1)
        try await fixture.prepare()
        let original = try #require(fixture.home.snapshot?.context)
        let request = ClubHomeActionRequest(context: original, action: .movieNight(eventID: fixture.eventID))
        let first = fixture.users.selectedUser
        fixture.users.selectedUser = fixture.users.users.first { $0.id != first?.id }
        fixture.users.selectedUser = first
        #expect(fixture.home.snapshot == nil)
        expectUnavailable(request, fixture: fixture)
        try await fixture.settled()
        #expect(fixture.home.snapshot?.context.personalActivationID != original.personalActivationID)
        #expect(fixture.home.snapshot?.context.personalRatingContext == original.personalRatingContext)
        let secondContext = try #require(fixture.home.snapshot?.context)
        let groupRequest = ClubHomeActionRequest(context: secondContext, action: .movieNight(eventID: fixture.eventID))
        fixture.movies.activateGroup(id: "club-b", name: "Andere Gruppe", refresh: false)
        fixture.movies.activateGroup(id: "club-a", name: "Gruppe A", refresh: false)
        #expect(fixture.home.snapshot == nil)
        expectUnavailable(groupRequest, fixture: fixture)
        try await fixture.settled()
        #expect(fixture.home.snapshot?.context.writeContext.activationID != secondContext.writeContext.activationID)
        let fresh = try #require(fixture.home.snapshot?.context)
        #expect(ClubHomeActionResolver.resolve(.init(context: fresh, action: .movieNight(eventID: fixture.eventID)),
            input: fixture.home.inputProvider?()) == .navigate(.movieNight(fixture.eventID)))
        #expect(fixture.movieLoader.requestedGroups.isEmpty)
        #expect(fixture.ratingTransport.sent.isEmpty)
    }

    @Test func lifecycleReprojectionUsesChangedCalendarAndTimeZoneWithTheSameModelAndStores() async throws {
        let fixture = try ClubHomeFocusStoreFixture()
        defer { fixture.cleanup() }
        fixture.clock.now = fixture.data.date(year: 2026, month: 10, day: 19, hour: 6)
        try await fixture.prepare()
        #expect(fixture.home.snapshot?.nextMovieNight?.event.id == fixture.futureID)
        fixture.clock.timeZone = try #require(TimeZone(identifier: "Asia/Tokyo"))
        fixture.clock.calendar = Calendar(identifier: .buddhist)
        fixture.home.refresh() // The same entry point used by the shell's lifecycle hooks.
        try await fixture.settled()
        #expect(fixture.home.snapshot?.nextMovieNight?.event.id == fixture.eventID)
        #expect(fixture.home.snapshot?.nextMovieNight?.timing.day == .today)
        #expect(fixture.home.snapshot?.nextRefreshAt == fixture.data.date(year: 2026, month: 10, day: 19, hour: 12))
        #expect(fixture.home.snapshot?.yearlyGoal.year == 2569)
        #expect(fixture.movieLoader.requestedGroups.isEmpty)
        #expect(fixture.goalsCloud.calls == 0)
    }

    private func expectUnavailable(_ request: ClubHomeActionRequest, fixture: ClubHomeFocusStoreFixture) {
        guard case .unavailable = ClubHomeActionResolver.resolve(request, input: fixture.home.inputProvider?()) else {
            Issue.record("Ein Gruppen-/Profilrundlauf darf den ursprünglichen Kartenauftrag nicht reaktivieren.")
            return
        }
    }

    private func files(in root: URL) throws -> [String: Data] {
        guard let enumerator = FileManager.default.enumerator(at: root,
            includingPropertiesForKeys: [.isRegularFileKey]) else { return [:] }
        var result: [String: Data] = [:]
        for case let url as URL in enumerator {
            guard try url.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile == true else { continue }
            result[url.path.replacingOccurrences(of: root.path, with: "")] = try Data(contentsOf: url)
        }
        return result
    }
}
