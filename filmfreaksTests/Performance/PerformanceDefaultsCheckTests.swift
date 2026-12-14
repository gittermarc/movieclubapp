#if DEBUG
import Foundation
import Testing
@testable import filmfreaks

/// Suite validation only. The actual process transition belongs to the UI run.
@MainActor
struct PerformanceDefaultsCheckTests {
    private let check = PerformanceDefaultsCheck(sessionID: UUID().uuidString.lowercased())

    @Test func acceptsOnlyThePreparedIdentityAndLeavesTheSuiteUntouched() throws {
        let resources = DataSafetyResources(component: "performance-defaults")
        defer { try? resources.dispose() }
        try check.prepare(resources: resources)
        let defaults = resources.defaults
        let name = resources.suiteName
        let before = try #require(defaults.persistentDomain(forName: name))
        try check.verify(defaults: defaults, suite: name)
        let other = PerformanceDefaultsCheck(sessionID: UUID().uuidString.lowercased())
        #expect(throws: PerformanceDefaultsCheck.Failure.session) {
            try other.verify(defaults: defaults, suite: name)
        }
        let after = try #require(defaults.persistentDomain(forName: name))
        #expect(NSDictionary(dictionary: before).isEqual(to: after))
    }

    @Test func readableLaunchFileCannotSubstituteForLostSuiteMarker() throws {
        let resources = DataSafetyResources(component: "performance-lost-marker")
        defer { try? resources.dispose() }
        try check.prepare(resources: resources)
        resources.defaults.removeObject(forKey: PerformanceDefaultsCheck.marker)
        let fresh = PersistenceManager(baseDir: resources.rootURL, userDefaults: resources.defaults)
        let selected = try fresh.loadLaunchSelection()
        #expect(selected?.groupID == AppShellUITestFixture.groupA)
        #expect(selected?.memberID == PerformanceCollection.members[0].id)
        #expect(throws: PerformanceDefaultsCheck.Failure.session) {
            try check.verify(defaults: resources.defaults, suite: resources.suiteName)
        }
        let domain = resources.defaults.persistentDomain(forName: resources.suiteName)
        #expect(domain?[PerformanceDefaultsCheck.marker] == nil)
    }

    @Test(arguments: ["FilmFreaks.diskPersistence.v2.migrated",
                      "Onboarding_HasSeenQuickStart", "AppShellUITest_PreparedDefaults",
                      "GroupContextsById", "CurrentGroupId", "CurrentGroupName", "ff.selectedUser.byGroup.v1"])
    func missingSettingRejectsTheSample(key: String) throws {
        let resources = DataSafetyResources(component: "performance-missing-setting")
        defer { try? resources.dispose() }
        try check.prepare(resources: resources)
        resources.defaults.removeObject(forKey: key)
        #expect(throws: PerformanceDefaultsCheck.Failure.selection) {
            try check.verify(defaults: resources.defaults, suite: resources.suiteName)
        }
    }

    @Test func changedMemberInTheSameGroupRejectsTheSample() throws {
        let resources = DataSafetyResources(component: "performance-changed-member")
        defer { try? resources.dispose() }
        try check.prepare(resources: resources)
        let member = PerformanceCollection.members[1]
        SelectedUserSelectionStore.setSelectedUser(groupId: AppShellUITestFixture.groupA,
            userId: member.id, userName: member.name, defaults: resources.defaults)
        #expect(throws: PerformanceDefaultsCheck.Failure.selection) {
            try check.verify(defaults: resources.defaults, suite: resources.suiteName)
        }
    }
}
#endif
