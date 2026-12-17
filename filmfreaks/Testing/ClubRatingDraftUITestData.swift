#if DEBUG
import Foundation

@MainActor
enum ClubRatingDraftUITestData {
    static var isEnabled: Bool {
        AppShellUITestConfiguration.isEnabled && ProcessInfo.processInfo.arguments.contains("-club-rating-drafts")
    }
    static var probesSubmission: Bool {
        isEnabled && ProcessInfo.processInfo.arguments.contains("-club-rating-save-check")
    }
    static let newText = "  Meine angefangene Rezension.\n\nMit unverändertem zweitem Absatz.  "
    static let changeText = "  Meine noch nicht abgegebene Änderung.  "
    static let extraID = UUID(uuidString: "88888888-8888-4888-8888-000000000005")!
    static let fourthID = UUID(uuidString: "88888888-8888-4888-8888-000000000006")!
    static let corruptID = UUID(uuidString: "88888888-8888-4888-8888-000000000002")!

    /// Runs before the real shell can bind its catalog. A session marker keeps
    /// successful submit/discard results intact across a test's app relaunch.
    static func seed(root: URL, defaults: UserDefaults, movies: [Movie]) throws {
        guard isEnabled, !defaults.bool(forKey: "ClubRatingDrafts_Seeded") else { return }
        let reviewer = AppShellUITestFixture.members[0]
        let ids = [AppShellUITestFixture.movieID, AppShellUITestFixture.ratedMovieID, extraID, fourthID]
        // The staging case adds a fresh draft after discarding its old copy.
        // The other three must be historical, not future-dated by the 2030
        // movie-night scenario, or the new one cannot enter the top three.
        let historical = ProcessInfo.processInfo.arguments.contains("-club-rating-staging-history")
        let seedDate = historical ? Date(timeIntervalSince1970: 1_700_000_000) : AppShellUITestClubData.now
        for (index, id) in ids.enumerated() {
            guard let movie = movies.first(where: { $0.id == id }) else { throw CocoaError(.fileReadNoSuchFile) }
            let key = RatingDraftKey(groupId: AppShellUITestFixture.groupA, movieId: id, reviewerId: reviewer.id)
            let baseline = AppShellUITestConfiguration.clubScenario == "draft-conflict" && index == 1
                ? nil : movie.ratings.first { $0.reviewerId == reviewer.id }
            let draft = RatingDraft(key: key,
                content: RatingDraftContent(scores: [.emotion: 2], fazitScore: 8,
                    comment: index == 1 ? changeText : (index == 0 ? newText : "Weiterer lokaler Entwurf \(index)")),
                updatedAt: seedDate.addingTimeInterval(Double(40 - index * 10)), baseline: baseline)
            let url = GroupScopedStorage.ratingDraftURL(root: root, key: key)
            try AtomicRatingDraftFileAccess().writeDataAtomically(JSONEncoder().encode(draft), to: url)
        }
        let corruptKey = RatingDraftKey(groupId: AppShellUITestFixture.groupA, movieId: corruptID, reviewerId: reviewer.id)
        try AtomicRatingDraftFileAccess().writeDataAtomically(Data("broken-draft-json".utf8),
            to: GroupScopedStorage.ratingDraftURL(root: root, key: corruptKey))
        defaults.set(true, forKey: "ClubRatingDrafts_Seeded")
    }
}
#endif
