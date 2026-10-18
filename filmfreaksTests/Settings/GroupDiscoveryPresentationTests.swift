import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct GroupDiscoveryPresentationTests {
    @Test func initialAndLoadingStatesDoNotClaimAnEmptyMembership() {
        var result = makeResult()
        let initial = GroupDiscoveryPresentation(result: result)
        #expect(initial.title == "Gruppen noch nicht geprüft")
        #expect(!result.isConfirmedEmpty)

        result.phase = .loading
        let loading = GroupDiscoveryPresentation(result: result)
        #expect(loading.isLoading)
        #expect(loading.title == "Gruppen werden geprüft")
        #expect(!result.isConfirmedEmpty)
    }

    @Test func cachedGroupIsExplicitlyLastKnownAndDoesNotClaimCloudPermission() {
        let entry = GroupDiscoveryEntry(context: group(), availability: .lastKnown)
        #expect(GroupDiscoveryPresentation.badge(for: entry) == "Zuletzt bekannt")
        let detail = GroupDiscoveryPresentation.detail(for: entry)
        #expect(detail.contains("nicht bestätigt"))
        #expect(detail.contains("Cloud-Aktionen"))
        #expect(detail.contains("gesperrt"))
    }

    @Test func partialResultExplainsTheScopeAndKeepsTheActualFailureReadable() {
        var result = makeResult()
        let failure = GroupDiscoveryFailure(kind: .temporary, message: "Netzwerk beim Laden geteilter Gruppen unterbrochen.")
        result.phase = .partial
        result.account = .available
        result.owned = GroupDiscoveryScopeResult(scope: .private,
            entries: [GroupDiscoveryEntry(context: group(), availability: .verified)], isComplete: true)
        result.shared = GroupDiscoveryScopeResult(scope: .shared,
            problems: [failure], isComplete: false)

        let presentation = GroupDiscoveryPresentation(result: result)
        #expect(presentation.title == "Gruppen teilweise geprüft")
        #expect(presentation.scopeDetails.contains("Eigene Gruppen: Abruf abgeschlossen, 1 bestätigt."))
        #expect(presentation.scopeDetails.contains("Geteilte Gruppen: noch nicht vollständig geprüft, 0 bestätigt."))
        #expect(presentation.problems.contains(failure.message))
        #expect(!result.isConfirmedEmpty)
    }

    @Test func anUnavailableRootShowsItsActualErrorAndHasNoOwnershipPromise() {
        let failure = GroupDiscoveryFailure(kind: .permissionDenied, message: "Die Freigabe wurde widerrufen.")
        let entry = GroupDiscoveryEntry(context: group(), availability: .unavailable, problem: failure)
        #expect(GroupDiscoveryPresentation.badge(for: entry) == "Nicht verfügbar")
        #expect(GroupDiscoveryPresentation.detail(for: entry) == failure.message)
    }

    @Test func accountFailureIsNotRewrittenAsMissingGroups() {
        var result = makeResult()
        result.phase = .failed
        result.account = .couldNotDetermine
        result.accountProblem = GroupDiscoveryFailure(kind: .temporary,
            message: "Der iCloud-Accountstatus konnte gerade nicht ermittelt werden.")
        let presentation = GroupDiscoveryPresentation(result: result)
        #expect(presentation.title == "Gruppenprüfung fehlgeschlagen")
        #expect(presentation.problems == [result.accountProblem!.message])
        #expect(!result.isConfirmedEmpty)
    }

    @Test func confirmedEmptyNeedsBothCompletedScopes() {
        var result = makeResult()
        result.phase = .loaded
        result.account = .available
        result.owned.isComplete = true
        result.shared.isComplete = true
        #expect(result.isConfirmedEmpty)
        #expect(GroupDiscoveryPresentation(result: result).detail.contains("vollständige Abruf"))
        result.shared.isComplete = false
        #expect(!result.isConfirmedEmpty)
    }

    private func makeResult() -> GroupDiscoveryResult {
        GroupDiscoveryResult(ticket: GroupDiscoveryTicket(requestID: UUID(), runtimeID: UUID(), contextRevision: UUID()))
    }

    private func group() -> GroupContext {
        let id = "9D403C9E-0064-4B1D-8477-0C82AC0A1322"
        return GroupContext(id: id, name: "Filmfreunde", scope: .private,
                            zoneName: "group.\(id)", ownerName: "__defaultOwner__")
    }
}
