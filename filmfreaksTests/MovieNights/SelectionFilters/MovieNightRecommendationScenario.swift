import Foundation
import Testing
@testable import filmfreaks

/// Two distinct UUIDs share a display name. The proposer favours B (8 vs 2),
/// the other member favours A more strongly (10 vs 1). Only the proposer replies.
@MainActor
struct MovieNightRecommendationScenario {
    let fixture: CompletionWorkflowFixture
    let model: MovieNightFilmPollCreateModel
    let filters: MovieSelectionFilterSession
    let reads: TestEventCounter
    let a: UUID
    let b: UUID

    init(_ f: CompletionWorkflowFixture) throws {
        typealias Club = MovieTasteClubFixture
        let runtime = DataSafetyRuntime.currentSnapshot
        try #require(runtime.launchDecision.mode == .testing)
        try #require(runtime.requiresIsolation && !runtime.allowsLiveServices)
        try #require(f.users.activeRefreshContext == f.movies.ratingWriteContext)
        try #require(f.nights.isLoaded)
        fixture = f
        let now = f.control.instant
        var first = Movie(id: Club.id(21), title: "A", year: "2025",
                          genreIds: [28], addedAt: now)
        var second = Movie(id: Club.id(22), title: "B", year: "2025",
                           genreIds: [18], addedAt: now.addingTimeInterval(-60))
        first.groupId = f.group
        second.groupId = f.group
        a = first.id
        b = second.id
        var action = Club.film(11, [Club.row(51, f.member, 2), Club.row(52, f.namesake, 10)])
        var drama = Club.film(12, [Club.row(53, f.member, 8), Club.row(54, f.namesake, 1)], genre: 18)
        action.groupId = f.group
        drama.groupId = f.group
        f.movies.movies = [action, drama]
        f.movies.backlogMovies = [first, second]
        f.persistence.flushPendingWritesForTesting()
        model = FilmPollUISupport.creation(f, eventID: f.event.id)
        let counter = TestEventCounter()
        reads = counter
        filters = MovieSelectionFilterSession(
            reader: MovieSelectionCacheReader { _ in
                counter.increment()
                return .init(status: .missing)
            },
            enrichment: MovieSelectionEnrichmentModel(now: { now }),
            providerReader: MovieSelectionProviderCacheReader { _, _ in
                counter.increment()
                return .init(country: nil, outcome: .unknown, status: .unavailable, cachedAt: nil)
            }, now: { now })
        filters.bindActivationSources(movies: f.movies, users: f.users, metadata: nil)
        refreshFilters()
    }

    func refreshFilters() {
        let f = fixture
        filters.update(movies: snapshot.sourceMovies, context: .init(context: f.movies.ratingWriteContext,
            memberID: f.users.selectedUser?.id, profileActivationID: f.users.groupActivationID))
    }

    var snapshot: MovieNightPollPickerSnapshot {
        MovieNightPollPickerSnapshot(model: model, filters: filters, search: "")
    }

    var request: MovieNightRecommendationRequest { snapshot.request }

    func checkRoster(_ request: MovieNightRecommendationRequest, expected: Set<UUID>) throws {
        let f = fixture
        let projected = try #require(request.input)
        let actual = Set(f.users.users.compactMap { user -> UUID? in
            let response = f.nights.effectiveResponse(for: f.group, eventId: f.event.id, userId: user.id)
            return response?.validity == .current && response?.decision == .accepted ? user.id : nil
        })
        #expect(actual == expected)
        #expect(projected.acceptedMemberIDs == actual)
    }

    func answer(_ decision: MovieNightResponse.Decision, seconds: TimeInterval = 0) async throws {
        let f = fixture
        let event = try f.currentPlanningEvent()
        let old = f.nights.response(for: f.group, eventId: event.id, userId: f.member.id)
        let command = try MovieNightAnswerChange(term: event.termIdentity(), userID: f.member.id,
            userName: f.member.name, decision: decision, expectedResponse: old,
            requestedAt: f.control.instant.addingTimeInterval(seconds))
        let outcome = await f.nights.answer(command, authority: f.planningAuthority())
        try #require(outcome == .confirmed(command.operationID))
        let unchanged = try f.currentPlanningEvent()
        #expect(unchanged == event)
    }

    func move() async throws {
        let f = fixture
        let previous = try f.currentPlanningEvent()
        let command = MovieNightEventChange(baseline: previous,
            proposedStart: previous.proposedStart.addingTimeInterval(86_400),
            requestedAt: f.control.instant.addingTimeInterval(1))
        let outcome = await f.nights.apply(command, authority: f.planningAuthority())
        try #require(outcome == .confirmed(command.operationID))
        let moved = try f.currentPlanningEvent()
        let term = try moved.termIdentity()
        #expect(term.revisionID == command.operationID)
        let status = f.nights.effectiveResponse(for: f.group, eventId: moved.id, userId: f.member.id)
        #expect(status?.validity == .needsAnswer)
    }

    func run(_ session: MovieNightRecommendationSession) async throws -> MovieNightRecommendationResult {
        let query = request
        session.update(query, current: { self.request })
        try await dataSafetyEventually("Die Rangfolge muss für die aktuelle Auswahl fertig werden.") {
            !session.isLoading && session.result(for: query) != nil
        }
        return try #require(session.result(for: query))
    }
}
