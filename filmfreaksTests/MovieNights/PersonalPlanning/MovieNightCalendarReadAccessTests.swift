import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightCalendarReadAccessTests {
    private func result() -> GroupDiscoveryResult {
        GroupDiscoveryResult(ticket: GroupDiscoveryTicket(requestID: UUID(), runtimeID: UUID(), contextRevision: UUID()))
    }

    @Test func transientFailuresRemainDistinctFromConfirmedLoss() {
        let group = UUID().uuidString
        var value = result()
        value.phase = .failed
        value.account = .temporarilyUnavailable
        value.shared.rootProblems[group] = GroupDiscoveryFailure(kind: .temporary, message: "Offline")
        #expect(MovieNightCalendarReadAccess.permits(value, groupID: group))
        let deniedKinds: [GroupDiscoveryFailure.Kind] = [.missing, .permissionDenied]
        for kind in deniedKinds {
            value.shared.rootProblems[group] = GroupDiscoveryFailure(kind: kind, message: "Nicht verfügbar")
            #expect(!MovieNightCalendarReadAccess.permits(value, groupID: group))
        }
        value.shared.rootProblems = [:]
        value.phase = .loaded
        value.account = .available
        value.owned.isComplete = true
        value.shared.isComplete = true
        #expect(!MovieNightCalendarReadAccess.permits(value, groupID: group))
        #expect(MovieNightCalendarReadAccess.permits(value, groupID: "legacy-club"))
    }

    @Test func availableReadOnlySharedContextNeedsNoGroupWritePermission() {
        let group = UUID().uuidString
        var value = result()
        value.account = .available
        value.phase = .loaded
        let context = GroupContext(id: group, name: "Club", scope: .shared,
            zoneName: "group.\(group)", ownerName: "owner")
        value.shared.entries = [GroupDiscoveryEntry(context: context, availability: .verified)]
        #expect(MovieNightCalendarReadAccess.permits(value, groupID: group))
        value.shared.entries = [GroupDiscoveryEntry(context: context, availability: .lastKnown,
            problem: GroupDiscoveryFailure(kind: .temporary, message: "Offline"))]
        #expect(MovieNightCalendarReadAccess.permits(value, groupID: group))
    }

    @Test(arguments: [GroupDiscoveryAccount.noAccount, .restricted])
    func confirmedAccountLossBlocksPersonalReadAdmission(account: GroupDiscoveryAccount) {
        var value = result()
        value.account = account
        #expect(!MovieNightCalendarReadAccess.permits(value, groupID: "legacy-club"))
    }
}
