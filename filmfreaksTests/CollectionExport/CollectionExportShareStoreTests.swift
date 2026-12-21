#if DEBUG && targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

@MainActor
@Suite(.serialized)
struct CollectionExportShareStoreTests {
    private typealias Club = YearInReviewHistory
    enum Change: Sendable { case group, activation, profile, roster, watched, backlog, account, discovery }

    @Test(arguments: [Change.group, .activation, .profile, .roster, .watched, .backlog, .account, .discovery])
    func immediateRecoveryCannotResurrectAnOutstandingProvider(change: Change) async throws {
        try await CollectionExportShareRig.check(format: .csv(.semicolon)) { rig in
            rig.tap()
            let sheet = try await rig.mounted()
            let provider = try sheet.provider()
            let sessionID = try #require(rig.handoff.activeSessionID)
            let generation = rig.opening.generation
            let queued = CollectionExportShareRead(provider, type: sheet.item.typeIdentifier)
            interruptAndRestore(change, in: rig.stores)
            try await queued.expect(nil)
            try await dataSafetyEventually("Die alte Übergabe muss genau einmal geschlossen werden.") {
                sheet.dismissals == 1
            }
            #expect(rig.opening.generation != generation)
            #expect(rig.opening.preview == nil && rig.opening.options == CollectionExportOptions())
            #expect(rig.handoff.activeSessionID == sessionID && rig.opening.share.busy)
            sheet.remove()
            sheet.events.complete(.finished)
            try await CollectionExportShareRead(provider, type: sheet.item.typeIdentifier).expect(nil)
            #expect(rig.handoff.activeSessionID == nil && !rig.opening.share.busy)
            #expect(rig.opening.state == .unavailable && rig.opening.share.outcome == nil)
            #expect(rig.factories == 1 && sheet.dismissals == 1)
        }
    }

    private func interruptAndRestore(_ change: Change, in stores: CollectionExportTestStores) {
        let movies = stores.movies
        let users = stores.users
        let groups = stores.groups
        switch change {
        case .group:
            let context = movies.ratingWriteContext
            movies.activateGroup(id: "review-other", name: nil, refresh: false)
            users.activate(context: movies.ratingWriteContext)
            movies.activateGroup(id: Club.group, name: nil, refresh: false)
            stores.publish(watched: Club.watched, backlog: CollectionExportHistory.backlog)
            users.selectedUser = Club.a
            #expect(movies.currentGroupId == context.groupId && movies.ratingWriteContext != context)
        case .activation:
            let old = users.groupActivationID
            users.activeRefreshContext = nil
            users.activate(context: movies.ratingWriteContext)
            #expect(users.groupActivationID != old)
        case .profile:
            users.selectedUser = Club.b
            users.selectedUser = Club.a
        case .roster:
            users.isApplyingCloudUpdate = true
            users.users = [Club.a, Club.b]
            users.users = Club.members
            users.isApplyingCloudUpdate = false
        case .watched:
            movies.isApplyingCloudUpdate = true
            movies.movies = []
            movies.movies = Club.watched
            movies.isApplyingCloudUpdate = false
        case .backlog:
            movies.isApplyingCloudUpdate = true
            movies.backlogMovies = []
            movies.backlogMovies = CollectionExportHistory.backlog
            movies.isApplyingCloudUpdate = false
        case .account:
            let original = groups.discovery
            groups.discovery.account = .noAccount
            groups.discovery = original
        case .discovery:
            let original = groups.discovery
            groups.discovery.owned.rootProblems[Club.group] = GroupDiscoveryTestFixtures.denied
            groups.discovery = original
        }
    }

    enum Session: Sendable { case movies, members, discovery }

    @Test(arguments: [Session.movies, .members, .discovery])
    func everyLoadRechecksUnpublishedSessionIdentities(session: Session) async throws {
        try await CollectionExportShareRig.check { rig in
            rig.tap()
            let sheet = try await rig.mounted()
            let provider = try sheet.provider()
            let file = try #require(rig.opening.file(generation: rig.opening.generation))
            let type = sheet.item.typeIdentifier
            try await CollectionExportShareRead(provider, type: type).expect(file.data)
            switch session {
            case .movies: rig.stores.movies.invalidateCloudRefreshRuntime()
            case .members: rig.stores.users.invalidateRefreshSession()
            case .discovery: rig.stores.groups.discoveryRuntimeID = UUID()
            }
            // No state read or SwiftUI notification before the second load.
            try await CollectionExportShareRead(provider, type: type).expect(nil)
            try await dataSafetyEventually("Die ungültige Sitzung muss den Dialog schließen.") {
                sheet.dismissals == 1
            }
            #expect(rig.opening.preview == nil && rig.handoff.activeSessionID != nil)
            sheet.remove()
            #expect(rig.handoff.activeSessionID == nil)
        }
    }

    @Test func aChangeInsideTheFactoryCannotSlipPastThePresentationCheck() async throws {
        try await CollectionExportShareRig.check { rig in
            let groups = rig.stores.groups
            rig.duringFactory = { groups.discoveryRuntimeID = UUID() }
            rig.tap()
            try #require(rig.handoff.activeSessionID != nil)
            try await dataSafetyEventually("Die nicht montierte Reservierung muss verfallen.") {
                rig.handoff.activeSessionID == nil
            }
            #expect(rig.factories == 1 && rig.sheets.isEmpty)
            #expect(rig.opening.options == CollectionExportOptions() && !rig.opening.share.busy)
        }
    }
}
#endif
