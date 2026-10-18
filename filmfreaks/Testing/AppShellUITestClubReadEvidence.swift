#if DEBUG
import Foundation

/// Captured only by explicit fixture controls. Image cache files are excluded;
/// watched films, draft/domain files, goals and the read marker are compared.
nonisolated struct AppShellUITestClubReadEvidence: Equatable {
    let movies: [Movie]
    let goals: [Int: Int]
    let persistedGoals: Data?
    let viewedAt: Date?
    let files: [String: Data]

    @MainActor init(fixture: AppShellUITestFixture) throws {
        movies = fixture.movieStore.movies
        goals = fixture.goalsStore.goalsByYear
        let group = fixture.movieStore.currentGroupId
        let defaults = AppShellUITestConfiguration.defaults
        persistedGoals = defaults.data(forKey: GroupScopedStorage.UserDefaultsKey.yearlyGoals(groupId: group))
        viewedAt = GroupActivitySessionStateStore.lastViewedAt(groupId: group,
            userId: fixture.userStore.selectedUser?.id, userName: fixture.userStore.selectedUser?.name,
            defaults: defaults)
        let root = AppShellUITestConfiguration.rootURL
        var contents: [String: Data] = [:]
        if let enumerator = FileManager.default.enumerator(at: root,
            includingPropertiesForKeys: [.isRegularFileKey], options: [.skipsHiddenFiles]) {
            for case let url as URL in enumerator {
                let relative = String(url.path.dropFirst(root.path.count + 1))
                if relative == "ArtworkCache" || relative.hasPrefix("ArtworkCache/") { continue }
                if try url.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile == true {
                    contents[relative] = try Data(contentsOf: url)
                }
            }
        }
        files = contents
    }
}

extension AppShellUITestFixture {
    func captureClubReadBaseline() {
        do {
            clubReadBaseline = try AppShellUITestClubReadEvidence(fixture: self)
            clubReadState = "baseline"
        } catch { clubReadState = "capture-failed" }
    }

    func compareClubReadEvidence() {
        do {
            guard let clubReadBaseline else { clubReadState = "missing-baseline"; return }
            let current = try AppShellUITestClubReadEvidence(fixture: self)
            clubReadState = current == clubReadBaseline && current.viewedAt == nil ? "unchanged" : "changed"
        } catch { clubReadState = "capture-failed" }
    }
}
#endif
