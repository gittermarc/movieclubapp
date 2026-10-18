import Foundation
import CloudKit
import Testing
@testable import filmfreaks

@MainActor
struct GroupDiscoveryFailureTests {
    @Test func unresolvedAndUnavailableAccountsDoNotEraseCachedGroups() async throws {
        for account in [GroupDiscoveryAccount.couldNotDetermine, .temporarilyUnavailable, .noAccount, .restricted] {
            let suite = try TestUserDefaultsSuite(), center = NotificationCenter()
            let context = GroupDiscoveryTestFixtures.context(), reader = GroupDiscoveryTestReader()
            GroupDiscoveryTestFixtures.cache(context, in: suite.defaults, center: center)
            reader.account = account
            let store = CloudKitGroupStore(reader: reader, defaults: suite.defaults, notificationCenter: center)
            let result = await store.refresh()
            #expect(result.account == account && result.phase == .failed)
            #expect(!result.isConfirmedEmpty && !result.problems.isEmpty)
            #expect(result.entry(for: context.id)?.availability == .lastKnown)
            #expect(!store.canUseCloudActions(for: context))
            #expect(reader.requestedScopes.isEmpty && reader.requestedRoots.isEmpty)
            #expect(GroupContextStore.context(forGroupId: context.id, defaults: suite.defaults) == context)
        }
    }

    @Test func accountTransportFailureIsPreservedAsAnActualFailure() async throws {
        let suite = try TestUserDefaultsSuite(), reader = GroupDiscoveryTestReader()
        reader.accountFailure = GroupDiscoveryTestFixtures.temporary
        let store = CloudKitGroupStore(reader: reader, defaults: suite.defaults)
        let result = await store.refresh()
        #expect(result.phase == .failed && !result.isConfirmedEmpty)
        #expect(result.problems == [GroupDiscoveryTestFixtures.temporary])
        #expect(reader.requestedScopes.isEmpty)
    }

    @Test func confirmedMissingAndDeniedRootsAreUnavailableWithoutGrantingCloudActions() async throws {
        for problem in [GroupDiscoveryTestFixtures.missing, GroupDiscoveryTestFixtures.denied] {
            let suite = try TestUserDefaultsSuite(), center = NotificationCenter()
            let context = GroupDiscoveryTestFixtures.context(), reader = GroupDiscoveryTestReader()
            GroupDiscoveryTestFixtures.cache(context, in: suite.defaults, center: center)
            reader.add(context)
            reader.rootFailures[context.zoneName] = problem
            let store = CloudKitGroupStore(reader: reader, defaults: suite.defaults, notificationCenter: center)
            let result = await store.refresh()
            let entry = try #require(result.entry(for: context.id))
            #expect(entry.availability == .unavailable)
            #expect(entry.problem == problem)
            #expect(!store.canUseCloudActions(for: context))
            if problem.kind == .permissionDenied { #expect(result.owned.problems.contains(problem)) }
            // A diagnostic status does not erase persisted routing or user data.
            #expect(GroupContextStore.context(forGroupId: context.id, defaults: suite.defaults) == context)
        }
    }

    @Test func actualCloudKitRootErrorsCannotTurnAnUncertainReadIntoAnEmptyInventory() async throws {
        let cases: [(CKError.Code, GroupDiscoveryFailure.Kind, GroupDiscoveryAvailability)] = [
            (.unknownItem, .missing, .unavailable), (.zoneNotFound, .missing, .unavailable),
            (.userDeletedZone, .missing, .unavailable), (.permissionFailure, .permissionDenied, .unavailable),
            (.notAuthenticated, .account, .lastKnown), (.networkUnavailable, .temporary, .lastKnown),
            (.networkFailure, .temporary, .lastKnown), (.serviceUnavailable, .temporary, .lastKnown),
            (.requestRateLimited, .temporary, .lastKnown), (.accountTemporarilyUnavailable, .temporary, .lastKnown),
            (.serverRejectedRequest, .other, .lastKnown)
        ]
        for (code, expectedKind, expectedAvailability) in cases {
            let suite = try TestUserDefaultsSuite(), center = NotificationCenter()
            let reader = GroupDiscoveryTestReader(), context = GroupDiscoveryTestFixtures.context()
            GroupDiscoveryTestFixtures.cache(context, in: suite.defaults, center: center)
            reader.add(context)
            reader.rootFailures[context.zoneName] = CKError(code, userInfo: [CKErrorRetryAfterKey: 7.0])
            let store = CloudKitGroupStore(reader: reader, defaults: suite.defaults, notificationCenter: center)
            let result = await store.refresh()
            let entry = try #require(result.entry(for: context.id))
            #expect(entry.availability == expectedAvailability)
            #expect(entry.problem?.kind == expectedKind)
            #expect(entry.problem?.retryAfter == 7)
            #expect(!store.canUseCloudActions(for: context))
            if expectedKind != .missing { #expect(!result.isConfirmedEmpty) }
        }
    }

    @Test func transientDiscoveryPreservesSelectionFilesDraftsAndOutboxBytes() async throws {
        let suite = try TestUserDefaultsSuite(), directory = try TemporaryDirectory()
        let center = NotificationCenter(), context = GroupDiscoveryTestFixtures.context()
        let reader = GroupDiscoveryTestReader()
        GroupDiscoveryTestFixtures.cache(context, in: suite.defaults, center: center)
        suite.defaults.set(context.id, forKey: GroupScopedStorage.UserDefaultsKey.currentGroupId)
        suite.defaults.set(context.name, forKey: GroupScopedStorage.UserDefaultsKey.currentGroupName)
        suite.defaults.set("Marc", forKey: GroupScopedStorage.UserDefaultsKey.selectedUserName)
        let draftKey = RatingDraftStorageTestFixtures.key(groupId: context.id)
        let files: [URL: Data] = [
            GroupScopedStorage.groupJSONFileURL(root: directory.url, groupId: context.id, fileName: "movies_watched.json"): Data("cached movies".utf8),
            GroupScopedStorage.groupJSONFileURL(root: directory.url, groupId: context.id, fileName: "users.json"): Data("cached members".utf8),
            GroupScopedStorage.ratingDraftURL(root: directory.url, key: draftKey): try JSONEncoder().encode(RatingDraftStorageTestFixtures.draft(key: draftKey)),
            GroupScopedStorage.movieCloudDirtyJournalURL(root: directory.url, groupId: context.id): Data("movie outbox".utf8),
            GroupScopedStorage.memberCloudDirtyJournalURL(root: directory.url, groupId: context.id): Data("member outbox".utf8)
        ]
        for (url, data) in files {
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try data.write(to: url)
        }
        let contextsBefore = GroupContextStore.loadDict(defaults: suite.defaults)
        reader.ownedFailure = GroupDiscoveryTestFixtures.temporary
        reader.sharedFailure = GroupDiscoveryTestFixtures.temporary
        let store = CloudKitGroupStore(reader: reader, defaults: suite.defaults, notificationCenter: center)
        let result = await store.refresh()
        #expect(!result.isConfirmedEmpty)
        #expect(suite.defaults.string(forKey: GroupScopedStorage.UserDefaultsKey.currentGroupId) == context.id)
        #expect(suite.defaults.string(forKey: GroupScopedStorage.UserDefaultsKey.currentGroupName) == context.name)
        #expect(suite.defaults.string(forKey: GroupScopedStorage.UserDefaultsKey.selectedUserName) == "Marc")
        #expect(GroupContextStore.loadDict(defaults: suite.defaults) == contextsBefore)
        for (url, bytes) in files { #expect(try Data(contentsOf: url) == bytes) }
    }
}
