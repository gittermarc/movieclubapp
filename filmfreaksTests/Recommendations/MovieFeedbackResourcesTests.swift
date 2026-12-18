import Foundation
import Testing
import UIKit
@testable import filmfreaks

@MainActor
struct MovieFeedbackResourcesTests {
    @Test func theShellAssemblyUsesOnlyItsSessionAndExistingDomainStores() async throws {
        try #require(DataSafetyRuntime.requiresIsolation && !DataSafetyRuntime.allowsLiveServices)
        let session = DataSafetyResources(component: "feedback-shell")
        let other = DataSafetyResources(component: "feedback-foreign")
        defer {
            try? session.dispose()
            try? other.dispose()
        }

        let group = "feedback-fixture"
        let person = User(id: UUID(uuidString: "C1148061-0089-40A9-B9AE-C92128842007")!, name: "Profil")
        session.defaults.set(group, forKey: GroupScopedStorage.UserDefaultsKey.currentGroupId)
        let movies = MovieStore(useCloud: false, dependencies: MovieStoreDependencies(
            persistence: session.persistence, defaults: session.defaults, networkIsAvailable: { false },
            automaticallyStartCloudSync: false, automaticallyLoadInitialCloudData: false,
            quickAddNow: { Date(timeIntervalSince1970: 1_700_000_000) },
            automaticallyEnrichMovieMetadata: false))
        let users = UserStore(useCloud: false, persistence: session.persistence, defaults: session.defaults)
        users.activate(context: movies.ratingWriteContext)
        users.users = [person]
        users.selectedUser = person
        let reader = GroupDiscoveryTestReader()
        let groups = CloudKitGroupStore(reader: reader, defaults: session.defaults,
                                        notificationCenter: NotificationCenter())
        let owner = session.makeMovieFeedback(movies: movies, users: users, groups: groups)
        let throughGroups = try #require(groups.movieFeedback)
        #expect(throughGroups === owner)
        #expect(throughGroups.store === owner.store)
        let context = try #require(owner.store.context)
        #expect(context.scope == MovieFeedbackScope(groupID: group, memberID: person.id))
        let saved = await owner.store.hide(movieID: 951_003, context: context)
        let entry = try #require(saved)
        let local = try await MovieFeedbackDisk(root: session.rootURL)
            .perform(.load, scope: context.scope, lease: MovieFeedbackLease())
        let foreign = try await MovieFeedbackDisk(root: other.rootURL)
            .perform(.load, scope: context.scope, lease: MovieFeedbackLease())
        #expect(local.entries == [entry])
        #expect(!foreign.exists)
        users.selectedUser = nil
        #expect(owner.store.context == nil)
        #expect(owner.store.entries.isEmpty)
        #expect(reader.requestedScopes.isEmpty)
        #expect(reader.requestedRoots.isEmpty)
    }

    @Test func protectedDataEventsBlockTheFileQueueUntilUnlock() async throws {
        try #require(DataSafetyRuntime.requiresIsolation && !DataSafetyRuntime.allowsLiveServices)
        let session = DataSafetyResources(component: "feedback-protection")
        defer { try? session.dispose() }
        let center = NotificationCenter()
        let gate = MovieFeedbackProtection(initiallyAvailable: true, center: center)
        let disk = MovieFeedbackDisk(root: session.rootURL, allowsAccess: {
            DataSafetyRuntime.requiresIsolation && gate.isAvailable
        })
        let scope = MovieFeedbackScope(groupID: nil, memberID: UUID())
        let entry = MovieFeedbackEntry(movieID: 951_003, changeID: UUID())
        center.post(name: UIApplication.protectedDataWillBecomeUnavailableNotification, object: nil)
        #expect(!gate.isAvailable)
        do {
            _ = try await disk.perform(.hide(entry), scope: scope, lease: MovieFeedbackLease())
            Issue.record("Bei gesperrten Dateien wurde eine Ausblendung bestätigt.")
        } catch let error as MovieFeedbackError {
            #expect(error == .unavailable)
        }
        center.post(name: UIApplication.protectedDataDidBecomeAvailableNotification, object: nil)
        #expect(gate.isAvailable)
        let result = try await disk.perform(.load, scope: scope, lease: MovieFeedbackLease())
        #expect(!result.exists)
        let saved = try await disk.perform(.hide(entry), scope: scope, lease: MovieFeedbackLease())
        #expect(saved.entries == [entry])
        #expect(saved.exists)
    }
}
