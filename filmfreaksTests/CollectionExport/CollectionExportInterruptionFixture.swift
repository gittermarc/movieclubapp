#if DEBUG && targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

@MainActor
extension CollectionExportTestStores {
    /// Simulate a single synchronous store publication or round trip. A bare
    /// snapshot may match again, but an interrupted opening must stay retired.
    func interruptExport(_ change: CollectionExportInterruptionTests.Change, source: CollectionExportSource) {
        let context = movies.ratingWriteContext
        let activation = users.groupActivationID
        let group = YearInReviewHistory.group
        let key = movies.groupKey(group)
        let original = groups.discovery
        let revision = movies.libraryRevision
        let members = users.memberStateRevision
        switch change {
        case .cache:
            movies.cacheLoadErrors[key] = "Lesefehler"
            #expect(denial == .cacheLoadFailed && !current(source))
            movies.cacheLoadErrors.removeValue(forKey: key)
            #expect(current(source))
        case .journal:
            movies.ratingRestoreErrors[key] = "Wiederherstellung gesperrt"
            #expect(denial == .ratingRestoreFailed && !current(source))
            movies.ratingRestoreErrors.removeValue(forKey: key)
            #expect(current(source))
        case .activation:
            movies.activateGroup(id: group, name: "Filmclub", refresh: false)
            #expect(denial == .unalignedStores)
            publish(watched: YearInReviewHistory.watched, backlog: CollectionExportHistory.backlog)
            users.selectedUser = YearInReviewHistory.a
            #expect(movies.ratingWriteContext != context && users.groupActivationID != activation)
            #expect(!current(source))
        case .account:
            groups.discovery.account = .noAccount
            #expect(denial == .accountUnavailable && !current(source))
            groups.discoveryRuntimeID = UUID()
            var recovered = original
            recovered.ticket = groups.discoveryTicket
            groups.discovery = recovered
            #expect(recovered.ticket.runtimeID != original.ticket.runtimeID && !current(source))
        case .ticket:
            groups.discoveryRequestID = UUID()
            #expect(denial == .staleDiscovery && !current(source))
            var renewed = original
            renewed.ticket = groups.discoveryTicket
            groups.discovery = renewed
            #expect(renewed.ticket.runtimeID == original.ticket.runtimeID)
            #expect(renewed.ticket.requestID != original.ticket.requestID && !current(source))
        case .readAccess:
            groups.discovery.owned.rootProblems[group] = GroupDiscoveryTestFixtures.denied
            #expect(denial == .accessDenied && !current(source))
            #expect(movies.currentGroupName == "Filmclub" && movies.ratingWriteContext == context)
            groups.discovery = original
            #expect(current(source))
        case .correction:
            movies.isApplyingCloudUpdate = true
            movies.movies[0].ratings[2].comment = "Korrigierter Text"
            movies.isApplyingCloudUpdate = false
            #expect(movies.libraryRevision != revision && users.memberStateRevision == members)
            #expect(!current(source))
        }
        #expect(movies.currentGroupId == group && movies.currentGroupName == "Filmclub")
        #expect(users.selectedUser == YearInReviewHistory.a && denial == nil)
    }
}
#endif
