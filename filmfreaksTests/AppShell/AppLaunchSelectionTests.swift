import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct AppLaunchSelectionTests {
    @Test func lastActivationAndExactProfileSurviveAnEmptyPreferencesDomain() throws {
        let files = DataSafetyResources(component: "launch-selection")
        defer { try? files.dispose() }
        let first = User(name: "Gleicher Name")
        let second = User(name: first.name)
        let movie = Movie(title: "Zuletzt aktiv", year: "2026")
        let group = UUID().uuidString
        try files.persistence.saveMoviesImmediately([movie], groupId: group)
        files.persistence.saveUsers([first, second], groupId: group)
        files.persistence.flushPendingWritesForTesting()

        let original = makeStores(files.persistence, files.defaults)
        #expect(!original.selection.hasCompletedQuickStart)
        original.movies.activateGroup(id: "other", name: "Andere", refresh: false)
        original.movies.activateGroup(id: group, name: "Club", refresh: false)
        #expect(original.users.currentGroupId == group)
        #expect(original.users.selectedUser == nil)
        original.users.selectedUser = second
        let activation = original.movies.ratingWriteContext
        let fresh = try TestUserDefaultsSuite()
        let disk = PersistenceManager(baseDir: files.rootURL, userDefaults: fresh.defaults)
        let restarted = makeStores(disk, fresh.defaults)
        #expect(restarted.selection.hasCompletedQuickStart)
        #expect(restarted.movies.currentGroupId == group)
        #expect(restarted.movies.currentGroupName == "Club")
        #expect(restarted.movies.ratingWriteContext != activation)
        #expect(restarted.movies.movies == [movie])
        #expect(restarted.users.currentGroupId == group)
        #expect(restarted.users.selectedUser == second)
        #expect(SelectedUserSelectionStore.selectedUserId(groupId: group, defaults: fresh.defaults) == second.id)
        #expect(GroupContextStore.context(forGroupId: group, defaults: fresh.defaults) == nil)
        #expect(restarted.movies.cloudStore == nil)
        #expect(!restarted.users.useCloud)
        disk.cancelPendingWritesForTesting()
    }

    @Test func explicitLocalChoiceAndLeavingWinOverStalePreferences() throws {
        let files = DataSafetyResources(component: "launch-local")
        defer { try? files.dispose() }
        let stores = makeStores(files.persistence, files.defaults)
        for leave in [false, true] {
            stores.movies.activateGroup(id: "old", name: "Alt", refresh: false)
            if leave { stores.movies.leaveCurrentGroup() }
            else { stores.movies.activateLocalGroup() }
            let stale = try TestUserDefaultsSuite()
            stale.defaults.set("old", forKey: GroupScopedStorage.UserDefaultsKey.currentGroupId)
            stale.defaults.set("Alt", forKey: GroupScopedStorage.UserDefaultsKey.currentGroupName)
            let disk = PersistenceManager(baseDir: files.rootURL, userDefaults: stale.defaults)
            let restarted = makeStores(disk, stale.defaults)
            #expect(restarted.selection.current?.target == .local)
            #expect(restarted.selection.hasCompletedQuickStart)
            #expect(restarted.movies.currentGroupId == nil)
            #expect(restarted.movies.currentGroupName == nil)
            #expect(restarted.users.currentGroupId == nil)
            disk.cancelPendingWritesForTesting()
        }
    }

    @Test func aMissingProfileWaitsForItsUUIDInsteadOfAdoptingANamesake() throws {
        let files = DataSafetyResources(component: "launch-member")
        defer { try? files.dispose() }
        let member = User(name: "Alex")
        let other = User(name: "Alex")
        let group = "shared"
        files.defaults.set(group, forKey: GroupScopedStorage.UserDefaultsKey.currentGroupId)
        files.defaults.set("Club", forKey: GroupScopedStorage.UserDefaultsKey.currentGroupName)
        SelectedUserSelectionStore.setSelectedUser(groupId: group, userId: member.id,
            userName: member.name, defaults: files.defaults)
        files.persistence.saveUsers([other], groupId: group)
        files.persistence.flushPendingWritesForTesting()
        let stores = makeStores(files.persistence, files.defaults)
        #expect(stores.users.selectedUser == nil)
        #expect(stores.movies.currentGroupName == "Club")
        let stored = try files.persistence.loadLaunchSelection()
        #expect(stored?.memberID == member.id)
        stores.users.applyCloudUsers(members: [.init(id: other.id, name: other.name)], groupId: group)
        #expect(stores.users.selectedUser == nil)
        stores.users.applyCloudUsers(members: [.init(id: member.id, name: "Umbenannt")], groupId: group)
        #expect(stores.users.selectedUser?.id == member.id)
        #expect(stores.users.selectedUser?.name == "Umbenannt")
    }

    private func makeStores(_ disk: PersistenceManager, _ defaults: UserDefaults)
        -> (selection: AppLaunchSelection, movies: MovieStore, users: UserStore) {
        let selection = AppLaunchSelection(persistence: disk, defaults: defaults)
        let movies = MovieStore(useCloud: false, dependencies: MovieStoreDependencies(
            persistence: disk, defaults: defaults, networkIsAvailable: { false },
            automaticallyStartCloudSync: false, automaticallyEnrichMovieMetadata: false
        ), launchSelection: selection)
        let users = UserStore(useCloud: false, persistence: disk, defaults: defaults,
            launchSelection: selection, contextProvider: { movies.ratingWriteContext })
        movies.contextDidActivate = { [weak users] context in users?.activate(context: context) }
        users.activate(context: movies.ratingWriteContext)
        return (selection, movies, users)
    }
}
