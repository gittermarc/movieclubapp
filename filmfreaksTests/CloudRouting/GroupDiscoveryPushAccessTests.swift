import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct GroupDiscoveryPushAccessTests {
    @Test func cachedPushTargetStillReadsItsExactRootAndUsesItsCurrentName() async throws {
        let suite = try TestUserDefaultsSuite(), center = NotificationCenter()
        let cached = GroupDiscoveryTestFixtures.context(name: "Gespeicherter Name")
        var current = cached
        current.name = "Aktueller Cloudname"
        GroupDiscoveryTestFixtures.cache(cached, in: suite.defaults, center: center)
        let reader = GroupDiscoveryTestReader()
        reader.add(current)
        let store = CloudKitGroupStore(reader: reader, defaults: suite.defaults, notificationCenter: center)
        let resolved = try await store.resolveAccessiblePushGroup(cached.id)
        #expect(resolved == current)
        #expect(reader.requestedScopes.isEmpty)
        #expect(reader.requestedRoots == [GroupDiscoveryZone(zoneName: cached.zoneName, ownerName: cached.ownerName)])
        #expect(reader.accountsEntered.value == 1)
        #expect(GroupContextStore.context(forGroupId: cached.id, defaults: suite.defaults) == cached)
        #expect(!store.canUseCloudActions(for: cached))
    }

    @Test func anUnrelatedScopeFailureDoesNotDiscardAnAccessibleDiscoveredPushTarget() async throws {
        for targetScope in [GroupScope.private, .shared] {
            let suite = try TestUserDefaultsSuite(), reader = GroupDiscoveryTestReader()
            let context = GroupDiscoveryTestFixtures.context(scope: targetScope)
            reader.add(context)
            if targetScope == .private { reader.sharedFailure = GroupDiscoveryTestFixtures.temporary }
            else { reader.ownedFailure = GroupDiscoveryTestFixtures.temporary }
            let store = CloudKitGroupStore(reader: reader, defaults: suite.defaults)
            let resolved = try await store.resolveAccessiblePushGroup(context.id)
            #expect(resolved == context)
            // Discovery is a hint; the second read is the actual admission check.
            #expect(reader.requestedRoots.count == 2)
            #expect(reader.requestedRoots.allSatisfy { $0.zoneName == context.zoneName })
            #expect(GroupContextStore.context(forGroupId: context.id, defaults: suite.defaults) == nil)
        }
    }

    @Test func missingUndiscoveredTargetDistinguishesUnknownFromIncompleteDiscovery() async throws {
        for incomplete in [false, true] {
            let suite = try TestUserDefaultsSuite(), reader = GroupDiscoveryTestReader()
            if incomplete { reader.sharedFailure = GroupDiscoveryTestFixtures.temporary }
            let store = CloudKitGroupStore(reader: reader, defaults: suite.defaults)
            let failure = await pushFailure { try await store.resolveAccessiblePushGroup(UUID().uuidString) }
            #expect(failure == (incomplete ? "temporary" : "unknown"))
            #expect(reader.requestedScopes == [.private, .shared])
            #expect(reader.requestedRoots.isEmpty)
        }
    }

    @Test func aRootFailureKeepsItsTargetIdentityWithoutACacheAndDespiteAnotherScopeFailure() async throws {
        for (problem, expected) in [
            (GroupDiscoveryTestFixtures.missing, "unknown"),
            (GroupDiscoveryTestFixtures.denied, "permission")
        ] {
            let suite = try TestUserDefaultsSuite(), reader = GroupDiscoveryTestReader()
            let context = GroupDiscoveryTestFixtures.context()
            reader.add(context)
            reader.rootFailures[context.zoneName] = problem
            reader.sharedFailure = GroupDiscoveryTestFixtures.temporary
            let store = CloudKitGroupStore(reader: reader, defaults: suite.defaults)
            let failure = await pushFailure { try await store.resolveAccessiblePushGroup(context.id) }
            #expect(failure == expected)
            #expect(GroupContextStore.context(forGroupId: context.id, defaults: suite.defaults) == nil)
            let result = await store.refresh()
            #expect(result.entry(for: context.id) == nil)
            #expect(result.problem(for: context.id) == problem)
            #expect(result.availability(for: context.id) == .unavailable)
            #expect(!result.isConfirmedEmpty)
        }
    }

    @Test func freshRootFailuresAndAccountStatesHavePrecisePushErrors() async throws {
        for (problem, expected) in [
            (GroupDiscoveryTestFixtures.missing, "unknown"),
            (GroupDiscoveryTestFixtures.denied, "permission"),
            (GroupDiscoveryTestFixtures.temporary, "temporary")
        ] {
            let suite = try TestUserDefaultsSuite(), center = NotificationCenter()
            let context = GroupDiscoveryTestFixtures.context(), reader = GroupDiscoveryTestReader()
            GroupDiscoveryTestFixtures.cache(context, in: suite.defaults, center: center)
            reader.add(context)
            reader.rootFailures[context.zoneName] = problem
            let store = CloudKitGroupStore(reader: reader, defaults: suite.defaults, notificationCenter: center)
            #expect(await pushFailure { try await store.resolveAccessiblePushGroup(context.id) } == expected)
            #expect(reader.requestedRoots.count == 1)
        }
        for (account, expected) in [
            (GroupDiscoveryAccount.couldNotDetermine, "temporary"), (.temporarilyUnavailable, "temporary"),
            (.noAccount, "permission"), (.restricted, "permission")
        ] {
            let suite = try TestUserDefaultsSuite(), center = NotificationCenter()
            let context = GroupDiscoveryTestFixtures.context(), reader = GroupDiscoveryTestReader()
            GroupDiscoveryTestFixtures.cache(context, in: suite.defaults, center: center)
            reader.account = account
            let store = CloudKitGroupStore(reader: reader, defaults: suite.defaults, notificationCenter: center)
            #expect(await pushFailure { try await store.resolveAccessiblePushGroup(context.id) } == expected)
            #expect(reader.requestedRoots.isEmpty && reader.requestedScopes.isEmpty)
        }
    }

    @Test func pushAdmissionCannotOutliveAccountInvalidationOrRemovedRouting() async throws {
        for removeRouting in [false, true] {
            let suite = try TestUserDefaultsSuite(), center = NotificationCenter()
            let context = GroupDiscoveryTestFixtures.context(), reader = GroupDiscoveryTestReader()
            let gate = SnapshotBuildTestGate()
            GroupDiscoveryTestFixtures.cache(context, in: suite.defaults, center: center)
            reader.add(context)
            reader.beforeRoot = { _, _ in await gate.wait() }
            let store = CloudKitGroupStore(reader: reader, defaults: suite.defaults, notificationCenter: center)
            let work = Task { await pushFailure { try await store.resolveAccessiblePushGroup(context.id) } }
            defer { gate.release() }
            try await reader.rootsEntered.wait()
            if removeRouting {
                GroupContextStore.remove(groupId: context.id, defaults: suite.defaults, notificationCenter: center)
            } else { store.invalidateDiscoverySession() }
            gate.release()
            #expect(await work.value == "temporary")
            #expect(!store.canUseCloudActions(for: context))
        }
    }

    private func pushFailure(_ operation: @MainActor () async throws -> GroupContext) async -> String {
        do {
            _ = try await operation()
            Issue.record("Expected push group admission to fail.")
            return "success"
        } catch let error as AppPushNavigationError {
            switch error {
            case .unknownGroup: return "unknown"
            case .noPermission: return "permission"
            case .temporarilyUnavailable: return "temporary"
            }
        } catch {
            Issue.record("Unexpected push admission error: \(error)")
            return "unexpected"
        }
    }
}
