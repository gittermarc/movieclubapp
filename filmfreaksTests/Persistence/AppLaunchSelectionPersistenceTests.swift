import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct AppLaunchSelectionPersistenceTests {
    @Test func aKnownGroupAloneDoesNotBypassWelcome() throws {
        let files = DataSafetyResources(component: "launch-fresh")
        defer { try? files.dispose() }
        let known = [GroupInfo(id: "only", name: "Nur bekannt")]
        files.defaults.set(try JSONEncoder().encode(known), forKey: GroupScopedStorage.UserDefaultsKey.knownGroups)
        let selection = AppLaunchSelection(persistence: files.persistence, defaults: files.defaults)
        #expect(!selection.hasCompletedQuickStart)
        #expect(try files.persistence.loadLaunchSelection() == nil)
        selection.finishQuickStartLocally(memberID: nil)
        let fresh = try TestUserDefaultsSuite()
        let disk = PersistenceManager(baseDir: files.rootURL, userDefaults: fresh.defaults)
        let next = AppLaunchSelection(persistence: disk, defaults: fresh.defaults)
        #expect(next.hasCompletedQuickStart)
        #expect(next.current?.target == .local)
    }

    @Test func legacyUpgradeRequiresAGroupBoundUUIDAndNeverUsesTheDisplayName() throws {
        let files = DataSafetyResources(component: "launch-migration")
        defer { try? files.dispose() }
        let group = "known"
        let member = User(name: "Alex")
        files.defaults.set(group, forKey: GroupScopedStorage.UserDefaultsKey.currentGroupId)
        let known = [GroupInfo(id: group, name: "Club")]
        files.defaults.set(try JSONEncoder().encode(known), forKey: GroupScopedStorage.UserDefaultsKey.knownGroups)
        files.persistence.saveUsers([member], groupId: group)
        files.persistence.flushPendingWritesForTesting()
        CurrentUserIdentityStore.setCurrentUser(id: member.id, name: member.name, defaults: files.defaults)
        let selection = AppLaunchSelection(persistence: files.persistence, defaults: files.defaults)
        #expect(selection.current?.groupName == "Club")
        #expect(selection.current?.memberID == member.id)
        selection.select(groupID: "different", name: "Club")
        selection.recordMember(member.id, groupID: group)
        #expect(selection.current?.memberID == nil)
        let disk = try files.persistence.loadLaunchSelection()
        #expect(disk?.groupID == "different")
        #expect(disk?.memberID == nil)
    }

    @Test func completedLocalSetupMigratesTheExactLocalProfile() throws {
        let files = DataSafetyResources(component: "launch-local-upgrade")
        defer { try? files.dispose() }
        let id = UUID()
        files.defaults.set(true, forKey: "Onboarding_HasSeenQuickStart")
        SelectedUserSelectionStore.setSelectedUser(groupId: nil, userId: id, userName: "Alex",
            defaults: files.defaults)
        let selection = AppLaunchSelection(persistence: files.persistence, defaults: files.defaults)
        #expect(selection.current?.target == .local)
        let stored = try files.persistence.loadLaunchSelection()
        #expect(stored?.memberID == id)
    }

    @Test func unreadableSelectionIsNotReplacedByEmptyStartupOrOldDefaults() throws {
        let files = DataSafetyResources(component: "launch-corrupt")
        defer { try? files.dispose() }
        let url = files.rootURL.appendingPathComponent("launch-selection-v1.json")
        let invalid = Data("invalid".utf8)
        try invalid.write(to: url)
        files.defaults.set("stale", forKey: GroupScopedStorage.UserDefaultsKey.currentGroupId)
        var failures = 0
        let selection = AppLaunchSelection(persistence: files.persistence, defaults: files.defaults,
            reportFailure: { failures += 1 })
        selection.finishQuickStartLocally(memberID: nil)
        #expect(failures == 1)
        #expect(selection.current == nil)
        #expect(try Data(contentsOf: url) == invalid)
        selection.select(groupID: "chosen", name: "Bewusst gewählt")
        let restored = try files.persistence.loadLaunchSelection()
        #expect(restored?.groupID == "chosen")
    }

    @Test func confirmedDepartureOnlyClearsTheMatchingTargetBeforeRefresh() throws {
        let files = DataSafetyResources(component: "launch-leave")
        defer { try? files.dispose() }
        let selection = AppLaunchSelection(persistence: files.persistence, defaults: files.defaults)
        selection.select(groupID: "active", name: "Club")
        selection.endAccess(groupID: "other")
        #expect(selection.current?.groupID == "active")
        selection.endAccess(groupID: "active")
        selection.rename(groupID: "active", name: "Verspätet")
        selection.recordMember(UUID(), groupID: "active")
        let stored = try files.persistence.loadLaunchSelection()
        #expect(stored?.target == .local)
        #expect(stored?.memberID == nil)
    }

    @Test func failedCheckpointKeepsTheLastConfirmedChoiceAndRetriesOnlyTheLatest() throws {
        let files = DataSafetyResources(component: "launch-write")
        defer { try? files.dispose() }
        let access = PersistenceCheckpointTestFileAccess()
        let disk = PersistenceManager(baseDir: files.rootURL, userDefaults: files.defaults, fileAccess: access)
        var warnings = 0
        let selection = AppLaunchSelection(persistence: disk, defaults: files.defaults,
            reportFailure: { warnings += 1 })
        selection.select(groupID: "A", name: "A")
        access.failWrites = true
        selection.select(groupID: "B", name: "B")
        selection.select(groupID: nil, name: nil)
        #expect(warnings == 1)
        #expect(selection.hasWriteFailure)
        let confirmed = try files.persistence.loadLaunchSelection()
        #expect(confirmed?.groupID == "A")
        access.failWrites = false
        selection.persistIfNeeded()
        #expect(!selection.hasWriteFailure)
        let recovered = try files.persistence.loadLaunchSelection()
        #expect(recovered?.target == .local)
    }
}
