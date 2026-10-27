import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightReminderDomainEvidenceTests {
    @Test func emptyMemberReadDoesNotPromotePreservedCacheToMembershipProof() async throws {
        let resources = DataSafetyResources(component: "reminder-member-empty")
        let reader = MemberReadGate()
        defer { reader.releaseAll(); try? resources.dispose() }
        let member = User(id: UUID(), name: "Marc")
        resources.persistence.saveUsers([member], groupId: "group-a")
        resources.persistence.flushPendingWritesForTesting()
        let store = UserStore(useCloud: false, persistence: resources.persistence,
            defaults: resources.defaults, automaticallyLoadInitialCloudData: false, memberReader: reader)
        let context = domainTestContext("group-a")
        store.activate(context: context)
        var proofs: [Set<UUID>] = []
        store.reminderDomainDidChange = { evidence in
            if case .memberRead(_, let readContext, _, _, let memberIDs, _) = evidence {
                #expect(readContext == context)
                proofs.append(memberIDs)
            }
        }
        reader.immediateMembers = []

        let result = await store.refreshFromCloudResult(context: context)

        #expect(result == .succeeded)
        #expect(store.users.map(\.id) == [member.id])
        #expect(proofs == [Set<UUID>()])
    }

    @Test func failedMemberReadPublishesFailureAndNoMembershipProof() async throws {
        let resources = DataSafetyResources(component: "reminder-member-failure")
        let reader = MemberReadGate()
        defer { reader.releaseAll(); try? resources.dispose() }
        let store = UserStore(useCloud: false, persistence: resources.persistence,
            defaults: resources.defaults, automaticallyLoadInitialCloudData: false, memberReader: reader)
        let context = domainTestContext("group-a")
        store.activate(context: context)
        var successes = 0
        var failures: [String] = []
        store.reminderDomainDidChange = { evidence in
            switch evidence {
            case .memberRead: successes += 1
            case .memberReadFailed(let groupID): failures.append(groupID)
            default: break
            }
        }
        let work = Task { await store.refreshFromCloudResult(context: context) }
        try await reader.entered.wait()
        reader.finish(.failure(DomainReadTestError.offline))
        _ = await work.value

        #expect(successes == 0)
        #expect(failures == ["group-a"])
    }

    @Test func startupAndPreservingLegacyReadDoNotConfirmAnOmittedCachedEvent() async throws {
        let resources = DataSafetyResources(component: "reminder-night-legacy")
        let reader = MovieNightReadGate()
        defer { reader.releaseAll(); try? resources.dispose() }
        let fixture = try ReminderStorageFixture(group: "group-a")
        let persistence = MovieNightLocalPersistence(baseDirectory: resources.rootURL)
        let store = MovieNightStore(useCloud: false, persistence: persistence,
            defaults: resources.defaults, cloudReader: reader)
        let context = domainTestContext("group-a")
        store.activate(context: context)
        var readCount = 0
        var confirmed: Set<UUID>?
        var cachedIDs: Set<UUID> = []
        store.reminderDomainDidChange = { evidence in
            if case .nightRead(_, _, _, _, let events, _, let confirmedIDs) = evidence {
                readCount += 1
                confirmed = confirmedIDs
                cachedIDs = Set(events.map(\.id))
            }
        }
        await store.initialLoadTask?.value
        #expect(readCount == 0)
        store.eventsByGroup["group-a"] = [fixture.event]
        store.persist()
        await store.flushPendingPersistence()
        reader.immediateSnapshot = .init(events: [], responses: [], activity: [], presets: [])

        let result = await store.refreshFromCloudResult(context: context)

        #expect(result == .succeeded)
        #expect(readCount == 1)
        #expect(confirmed == Set<UUID>())
        #expect(cachedIDs == [fixture.event.id])
        await store.flushPendingPersistence()
    }

    @Test func tombstoneIsDeliveredBeforeRemovalAndSubsequentReinsertion() async throws {
        let resources = DataSafetyResources(component: "reminder-night-tombstone")
        defer { try? resources.dispose() }
        let fixture = try ReminderStorageFixture(group: "group-a")
        let store = MovieNightStore(useCloud: false,
            persistence: MovieNightLocalPersistence(baseDirectory: resources.rootURL),
            defaults: resources.defaults)
        await store.initialLoadTask?.value
        store.eventsByGroup["group-a"] = [fixture.event]
        var order: [String] = []
        store.reminderDomainDidChange = { [weak store] evidence in
            switch evidence {
            case .eventRemoved(let groupID, let eventID):
                #expect(groupID == "group-a" && eventID == fixture.event.id)
                #expect(store?.eventsByGroup[groupID]?.contains { $0.id == eventID } == true)
                order.append("removed")
            case .nightChanged: order.append("changed")
            default: break
            }
        }

        _ = store.mergeEvents([], deleted: [fixture.event.id], groupId: "group-a")
        _ = store.mergeEvents([fixture.event], deleted: [], groupId: "group-a")

        #expect(order == ["removed", "changed", "changed"])
        #expect(store.eventsByGroup["group-a"]?.first?.id == fixture.event.id)
        await store.flushPendingPersistence()
    }

    @Test func accountInvalidationRejectsALateSuccessfulMemberProof() async throws {
        let resources = DataSafetyResources(component: "reminder-member-revoked")
        let reader = MemberReadGate()
        defer { reader.releaseAll(); try? resources.dispose() }
        let store = UserStore(useCloud: false, persistence: resources.persistence,
            defaults: resources.defaults, automaticallyLoadInitialCloudData: false, memberReader: reader)
        let context = domainTestContext("group-a")
        store.activate(context: context)
        var successes = 0
        var invalidations = 0
        store.reminderDomainDidChange = { evidence in
            switch evidence {
            case .memberRead: successes += 1
            case .memberSourceInvalidated: invalidations += 1
            default: break
            }
        }
        let work = Task { await store.refreshFromCloudResult(context: context) }
        try await reader.entered.wait()

        store.invalidateRefreshSession()
        reader.finish(.success([.init(id: UUID(), name: "Late")]))
        let result = await work.value

        #expect(result == .superseded)
        #expect(invalidations == 1)
        #expect(successes == 0)
    }

    @Test func localMemberDeletionEmitsExplicitLossBeforeChangingTheVisibleMembers() {
        let resources = DataSafetyResources(component: "reminder-member-local-delete")
        defer { try? resources.dispose() }
        let store = UserStore(useCloud: false, persistence: resources.persistence,
            defaults: resources.defaults, automaticallyLoadInitialCloudData: false)
        store.activate(context: domainTestContext("group-a"))
        let member = User(id: UUID(), name: "Marc")
        store.users = [member]
        var removals: [Set<UUID>] = []
        store.reminderDomainDidChange = { [weak store] evidence in
            if case .membersRemoved(let groupID, let memberIDs) = evidence {
                #expect(groupID == "group-a")
                #expect(store?.users.map(\.id) == [member.id])
                removals.append(memberIDs)
            }
        }

        store.deleteUsers(at: IndexSet(integer: 0))

        #expect(removals == [[member.id]])
        #expect(store.users.isEmpty)
    }

    @Test func aGroupCacheRoundTripDoesNotEmitAMemberLossOrAConfirmedRead() {
        let resources = DataSafetyResources(component: "reminder-member-cache-roundtrip")
        defer { try? resources.dispose() }
        let store = UserStore(useCloud: false, persistence: resources.persistence,
            defaults: resources.defaults, automaticallyLoadInitialCloudData: false)
        store.activate(context: domainTestContext("group-a"))
        var losses = 0
        var reads = 0
        store.reminderDomainDidChange = { evidence in
            switch evidence {
            case .membersRemoved: losses += 1
            case .memberRead: reads += 1
            default: break
            }
        }

        store.activate(context: domainTestContext("group-b"))
        store.activate(context: domainTestContext("group-a"))

        #expect(losses == 0)
        #expect(reads == 0)
    }
}
