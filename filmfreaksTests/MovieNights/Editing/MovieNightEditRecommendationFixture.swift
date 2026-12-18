import Foundation
import Testing
@testable import filmfreaks

/// The proposer edits a Drama. Only the namesake has accepted and prefers Action.
@MainActor
struct MovieNightEditRecommendationFixture {
    let form: MovieNightEditFormModel
    let filters: MovieSelectionFilterSession
    let alternative: Movie

    init(_ f: CompletionWorkflowFixture) async throws {
        typealias Club = MovieTasteClubFixture
        let runtime = DataSafetyRuntime.currentSnapshot
        try #require(runtime.launchDecision.mode == .testing)
        try #require(runtime.requiresIsolation && !runtime.allowsLiveServices)
        try #require(f.nights.isLoaded)
        try #require(f.users.activeRefreshContext == f.movies.ratingWriteContext)

        f.users.selectedUser = f.namesake
        let answer = try f.answerChange(.accepted)
        let recorded = await f.nights.answer(answer, authority: f.planningAuthority())
        try #require(recorded == .confirmed(answer.operationID))
        f.users.selectedUser = f.member
        await f.nights.flushPendingPersistence()

        var high = Club.film(11, [Club.row(51, f.namesake, 9)], genre: 28)
        var low = Club.film(12, [Club.row(52, f.namesake, 1)], genre: 18)
        high.groupId = f.group
        low.groupId = f.group
        f.movies.movies = [high, low]
        var action = Movie(id: Club.id(21), title: "Zug nach Hamburg", year: "2010",
            genreIds: [28], addedAt: CompletionTestData.date.addingTimeInterval(-172_800))
        action.groupId = f.group
        alternative = action
        f.movies.backlogMovies = [f.backlog, action]
        f.persistence.flushPendingWritesForTesting()

        form = try f.editForm()
        let now = f.control.instant
        filters = MovieSelectionFilterSession(reader: .init { _ in .init(status: .missing) },
            enrichment: MovieSelectionEnrichmentModel(now: { now }),
            providerReader: .init { _, _ in
                .init(country: nil, outcome: .unknown, status: .unavailable, cachedAt: nil)
            }, now: { now })
        filters.bindActivationSources(movies: f.movies, users: f.users, metadata: nil)
        updateSource()
    }

    func snapshot(search: String = "") -> MovieNightEditPickerSnapshot {
        MovieNightEditPickerSnapshot(model: form, filters: filters, search: search)
    }

    func updateSource() {
        filters.update(movies: form.choices, context: .init(context: form.movies.ratingWriteContext,
            memberID: form.users.selectedUser?.id, profileActivationID: form.users.groupActivationID))
    }
}
