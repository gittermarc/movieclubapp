#if targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct ClubHomeYearInReviewStoreTests {
    @Test func currentGatesBlockReviewEvenBeforeTheNextClubBuild() async throws {
        let fixture = try isolatedFixture()
        defer { fixture.cleanup() }
        fixture.users.selectedUser = nil
        try await fixture.prepare()
        let snapshot = try #require(fixture.home.snapshot)
        #expect(snapshot.context.selectedUserID == nil)
        #expect(snapshot.sourceState.canOpenYearInReview(in: snapshot.context))
        let request = ClubHomeActionRequest(context: snapshot.context, action: .yearInReview)
        expectAvailable(request, fixture)
        let movies = fixture.movies
        let key = movies.groupKey(movies.currentGroupId)
        movies.ratingRestoreErrors[key] = "Bewertungen fehlen"
        expectUnavailable(request, fixture)
        movies.ratingRestoreErrors.removeValue(forKey: key)
        movies.cacheLoadErrors[key] = "Cache unlesbar"
        expectUnavailable(request, fixture)
        movies.cacheLoadErrors.removeValue(forKey: key)
        fixture.users.activeRefreshContext = nil
        expectUnavailable(request, fixture)
        fixture.users.activeRefreshContext = movies.ratingWriteContext
        movies.isRepairingMovieCache = true
        expectUnavailable(request, fixture)
        let goal = ClubHomeActionRequest(context: snapshot.context, action: .goals)
        let duringRepair = fixture.home.inputProvider?()
        #expect(ClubHomeActionResolver.resolve(goal, input: duringRepair) == .navigate(.statistics(.goals)))
        try await dataSafetyEventually("Die Clubkarte muss den gesperrten Zugang sichtbar abbilden.") {
            guard let page = fixture.home.snapshot else { return false }
            return !page.sourceState.canOpenYearInReview(in: page.context)
        }
        movies.isRepairingMovieCache = false
        try await dataSafetyEventually("Nach Abschluss der Reparatur ist der Zugang wieder verfügbar.") {
            guard let page = fixture.home.snapshot else { return false }
            return page.sourceState.canOpenYearInReview(in: page.context)
        }
        expectAvailable(request, fixture)
        #expect(fixture.users.selectedUser == nil)
        #expect(fixture.movieLoader.requestedGroups.isEmpty)
        #expect(fixture.ratingTransport.sent.isEmpty)
        #expect(fixture.goalsCloud.calls == 0)
    }

    @Test func profileRosterAndActivationRoundTripsPermanentlyRetireDisplayedActions() async throws {
        let fixture = try isolatedFixture()
        defer { fixture.cleanup() }
        try await fixture.prepare()
        let users = fixture.users
        let original = try #require(fixture.home.snapshot?.context)
        let first = ClubHomeActionRequest(context: original, action: .yearInReview)
        let selected = try #require(users.selectedUser)
        let alternative = users.users.first { $0.id != selected.id }
        let other = try #require(alternative)
        users.selectedUser = other
        users.selectedUser = selected
        expectUnavailable(first, fixture)
        #expect(fixture.home.snapshot == nil)
        try await fixture.settled()
        let second = try currentRequest(fixture)
        #expect(second.context.personalRatingContext == original.personalRatingContext)
        #expect(second.context.personalActivationID != original.personalActivationID)
        let roster = users.users
        users.users = [other]
        users.users = roster
        expectUnavailable(second, fixture)
        try await fixture.settled()
        let third = try currentRequest(fixture)

        // Same film activation and same roster. A fresh UserStore activation alone is decisive.
        users.activeRefreshContext = nil
        users.activate(context: fixture.movies.ratingWriteContext)
        expectUnavailable(third, fixture)
        try await fixture.settled()
        let fourth = try currentRequest(fixture)
        #expect(fourth.context.writeContext == original.writeContext)
        #expect(fourth.context.personalRatingContext == original.personalRatingContext)
        fixture.movies.activateGroup(id: "club-b", name: nil, refresh: false)
        users.activate(context: fixture.movies.ratingWriteContext)
        fixture.movies.activateGroup(id: "club-a", name: nil, refresh: false)
        users.activate(context: fixture.movies.ratingWriteContext)
        expectUnavailable(fourth, fixture)
        try await fixture.settled()
        let fresh = try currentRequest(fixture)
        #expect(fresh.context.writeContext != original.writeContext)
        expectUnavailable(first, fixture)
        #expect(fixture.movieLoader.requestedGroups.isEmpty)
        #expect(fixture.ratingTransport.sent.isEmpty)
    }

    private func isolatedFixture() throws -> ClubHomeFocusStoreFixture {
        let runtime = DataSafetyRuntime.currentSnapshot
        try #require(runtime.launchDecision.mode == .testing)
        try #require(runtime.requiresIsolation && !runtime.allowsLiveServices)
        let fixture = try ClubHomeFocusStoreFixture()
        fixture.clock.calendar.locale = Locale(identifier: "de_DE")
        fixture.clock.calendar.timeZone = fixture.clock.timeZone
        fixture.users.activate(context: fixture.movies.ratingWriteContext)
        fixture.users.selectedUser = fixture.data.member
        return fixture
    }

    private func currentRequest(_ fixture: ClubHomeFocusStoreFixture) throws -> ClubHomeActionRequest {
        let context = try #require(fixture.home.snapshot?.context)
        let request = ClubHomeActionRequest(context: context, action: .yearInReview)
        expectAvailable(request, fixture)
        return request
    }

    private func expectAvailable(_ request: ClubHomeActionRequest, _ fixture: ClubHomeFocusStoreFixture) {
        guard case .navigate(.statistics(.yearInReview)) =
                ClubHomeActionResolver.resolve(request, input: fixture.home.inputProvider?()) else {
            Issue.record("Der lesbare lokale Stand muss aus dem Club erreichbar sein.")
            return
        }
    }

    private func expectUnavailable(_ request: ClubHomeActionRequest, _ fixture: ClubHomeFocusStoreFixture) {
        guard case .unavailable(let message) =
                ClubHomeActionResolver.resolve(request, input: fixture.home.inputProvider?()) else {
            Issue.record("Die alte oder vorübergehend unzulässige Clubaktion ist gesperrt.")
            return
        }
        #expect(!message.isEmpty)
    }
}
#endif
