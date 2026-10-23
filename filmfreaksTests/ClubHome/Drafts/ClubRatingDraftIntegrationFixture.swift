import Foundation
import Testing
@testable import filmfreaks

@MainActor
final class ClubRatingDraftIntegrationFixture {
    enum Failure: Error { case invalidSelection }
    let base: ClubHomeFocusStoreFixture
    let files = RatingDraftTestFileAccess()
    let timing = RatingCoordinatorTestClock()
    let store: RatingDraftStore
    let catalog: RatingDraftCatalogModel

    init() throws {
        let base = try ClubHomeFocusStoreFixture()
        self.base = base
        store = RatingDraftStore(rootURL: base.resources.rootURL.appendingPathComponent("drafts"),
            fileAccess: files, timing: timing, debounce: 600)
        catalog = RatingDraftCatalogModel(store: store)
    }

    func prepare(movies: [Movie]? = nil) async throws {
        if let movies { base.movies.movies = movies }
        await base.nights.initialLoadTask?.value
        try await base.prepare()
        catalog.bind(movieStore: base.movies, userStore: base.users)
        try await settled()
    }

    func settled() async throws {
        try await dataSafetyEventually("Home and the shared draft catalog must settle") {
            self.base.home.snapshot != nil && !self.base.home.isBuilding
                && self.catalog.snapshot.status != .loading && self.catalog.snapshot.status != .unavailable
        }
    }

    var input: ClubHomeSnapshotInput { base.home.inputProvider!() }
    var home: ClubHomeSnapshot { ClubHomeSnapshotBuilder.build(input: input) }
    var presentation: ClubRatingDraftPresentation {
        .project(home: home, catalog: catalog.snapshot, movies: base.movies.movies)
    }

    func key(_ movieID: UUID) -> RatingDraftKey {
        RatingDraftKey(groupId: base.movies.currentGroupId, movieId: movieID,
            reviewerId: base.users.selectedUser!.id)
    }

    @discardableResult
    func stage(_ movieID: UUID, text: String = "  Privater Rohtext\n\nZweiter Absatz.  ",
               date: Date? = nil, baseline: Rating? = nil) async throws -> RatingDraft {
        let key = key(movieID)
        _ = try await store.load(key: key)
        let draft = RatingDraft(key: key, content: RatingDraftContent(scores: [.emotion: 2],
            fazitScore: 8, comment: text), updatedAt: date ?? base.clock.now, baseline: baseline)
        try store.stage(draft)
        return draft
    }

    func selection(_ movieID: UUID) throws -> ClubRatingDraftSelection {
        let snapshot = catalog.snapshot
        let summary = try #require(snapshot.summaries.first { $0.key.movieId == movieID })
        return try #require(ClubRatingDraftSelection(context: input.context, catalog: snapshot, summary: summary))
    }

    func resolve(_ selection: ClubRatingDraftSelection) -> ClubHomeActionResolver.Resolution {
        let snapshot = catalog.snapshot
        return ClubHomeActionResolver.resolve(.init(context: selection.context, action: .resumeRating(selection)),
            input: input, drafts: catalog.isCurrent(snapshot) ? snapshot : nil)
    }

    func session(_ selection: ClubRatingDraftSelection) throws -> MovieRatingFlowSession {
        guard case .navigate(.rating(let request)) = resolve(selection) else {
            Issue.record("The current draft must resolve into the existing rating flow")
            throw Failure.invalidSelection
        }
        return MovieRatingFlowSession(request: request, draftStore: store, resumeAdmission: { [weak self] in
            guard let self else { return false }
            if case .navigate(.rating) = self.resolve(selection) { return true }
            return false
        })
    }

    func dispose() {
        files.operationGate.release()
        catalog.stop()
        base.cleanup()
    }
}
