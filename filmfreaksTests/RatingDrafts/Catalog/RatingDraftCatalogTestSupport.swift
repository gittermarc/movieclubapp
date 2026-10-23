import Foundation
import Testing
@testable import filmfreaks

@MainActor
final class RatingDraftCatalogFixture {
    let resources = DataSafetyResources(component: "draft-catalog")
    let files = RatingDraftCatalogFileAccess()
    let clock = RatingCoordinatorTestClock()
    let reviewerID = UUID()
    let activationID = UUID()
    let profileID = UUID()
    let memberActivationID = UUID()
    let root: URL
    let store: RatingDraftStore

    init() {
        root = resources.rootURL.appendingPathComponent("draft-owner", isDirectory: true)
        store = RatingDraftStore(rootURL: root, fileAccess: files, timing: clock, debounce: 600)
    }

    func key(group: String? = "club", movie: UUID = UUID(), reviewer: UUID? = nil) -> RatingDraftKey {
        RatingDraftKey(groupId: group, movieId: movie, reviewerId: reviewer ?? reviewerID)
    }

    func scope(_ movieIDs: Set<UUID>, group: String? = "club", reviewer: UUID? = nil,
               activation: UUID? = nil, profile: UUID? = nil) throws -> RatingDraftCatalogScope {
        try #require(RatingDraftCatalogScope(allowedMovieIDs: movieIDs, groupId: group,
            reviewerId: reviewer ?? reviewerID,
            writeContext: MovieRatingWriteContext(groupId: group, activationID: activation ?? activationID),
            profileActivationID: profile ?? profileID, memberGroupActivationID: memberActivationID))
    }

    func url(_ key: RatingDraftKey) -> URL { GroupScopedStorage.ratingDraftURL(root: root, key: key) }

    @discardableResult
    func seed(_ key: RatingDraftKey, text: String = "Privater Text") throws -> RatingDraft {
        let draft = RatingDraftStorageTestFixtures.draft(key: key, comment: text)
        try AtomicRatingDraftFileAccess().writeDataAtomically(JSONEncoder().encode(draft), to: url(key))
        return draft
    }

    func restart() -> RatingDraftStore {
        RatingDraftStore(rootURL: root, fileAccess: files, timing: clock, debounce: 600)
    }

    func diskBytes() throws -> [String: Data] {
        guard let paths = FileManager.default.enumerator(at: root, includingPropertiesForKeys: [.isRegularFileKey]) else {
            return [:]
        }
        var result: [String: Data] = [:]
        for case let url as URL in paths where try url.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile == true {
            result[url.path] = try Data(contentsOf: url)
        }
        return result
    }

    func dispose() {
        files.readGate.release()
        files.removeGate.release()
        try? resources.dispose()
    }
}
