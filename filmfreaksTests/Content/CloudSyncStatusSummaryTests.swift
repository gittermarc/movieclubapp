import Foundation
import Testing
@testable import filmfreaks

struct CloudSyncStatusSummaryTests {
    @Test func movieTotalAlreadyIncludesRatingQueueAndMembersAreAddedOnce() {
        let summary = CloudSyncStatusSummary.make(
            isMovieSyncing: false, moviePendingCount: 4, movieError: nil, movieLastSyncAt: nil,
            isMemberSyncing: false, memberPendingCount: 2, memberError: nil, memberLastSyncAt: nil
        )
        #expect(summary.pendingChangesCount == 6)
    }

    @Test func independentErrorsRemainVisibleTogether() {
        let summary = CloudSyncStatusSummary.make(
            isMovieSyncing: false, moviePendingCount: 1, movieError: " Bewertung fehlgeschlagen ", movieLastSyncAt: Date(),
            isMemberSyncing: false, memberPendingCount: 1, memberError: "Mitglied fehlgeschlagen", memberLastSyncAt: nil
        )
        #expect(summary.lastError == "Bewertung fehlgeschlagen\nMitglied fehlgeschlagen")
    }

    @Test func blankMovieErrorDoesNotHideMemberError() {
        let summary = CloudSyncStatusSummary.make(
            isMovieSyncing: false, moviePendingCount: 0, movieError: " ", movieLastSyncAt: nil,
            isMemberSyncing: false, memberPendingCount: 0, memberError: "Mitglied fehlgeschlagen", memberLastSyncAt: nil
        )
        #expect(summary.lastError == "Mitglied fehlgeschlagen")
    }

    @Test func duplicateErrorMessagesAppearOnce() {
        let summary = CloudSyncStatusSummary.make(
            isMovieSyncing: false, moviePendingCount: 1, movieError: "Offline", movieLastSyncAt: nil,
            isMemberSyncing: false, memberPendingCount: 1, memberError: " Offline ", memberLastSyncAt: nil
        )
        #expect(summary.lastError == "Offline")
    }

    @Test func memberStatusAndMostRecentSuccessAreIncluded() {
        let olderDate = Date(timeIntervalSince1970: 100)
        let newerDate = Date(timeIntervalSince1970: 200)
        let summary = CloudSyncStatusSummary.make(
            isMovieSyncing: false, moviePendingCount: 0, movieError: nil, movieLastSyncAt: olderDate,
            isMemberSyncing: true, memberPendingCount: 1, memberError: nil, memberLastSyncAt: newerDate
        )
        #expect(summary.isSyncing)
        #expect(summary.lastSyncAt == newerDate)
    }

    @Test func unavailableCountsCannotReduceOtherPendingWork() {
        let summary = CloudSyncStatusSummary.make(
            isMovieSyncing: false, moviePendingCount: -1, movieError: nil, movieLastSyncAt: nil,
            isMemberSyncing: false, memberPendingCount: 2, memberError: nil, memberLastSyncAt: nil
        )
        #expect(summary.pendingChangesCount == 2)
    }

    @Test func pendingRatingErrorIsShownInContentLine() {
        let presentation = ContentSyncStatusPresentation.make(
            isConnected: true, isSyncing: false, pendingChangesCount: 1, lastError: "Bewertung fehlgeschlagen"
        )
        #expect(presentation.shouldShow)
        #expect(presentation.iconName == "exclamationmark.triangle")
        #expect(presentation.labelText == "1 Änderung ausstehend – Sync-Problem")
    }

    @Test func emptyStatusLineIsHiddenAfterSuccessfulSync() {
        let presentation = ContentSyncStatusPresentation.make(
            isConnected: true, isSyncing: false, pendingChangesCount: 0, lastError: " "
        )
        #expect(presentation.shouldShow == false)
    }

    @Test func offlineStatusExplainsDurablePendingSaves() {
        let presentation = ContentSyncStatusPresentation.make(
            isConnected: false, isSyncing: true, pendingChangesCount: 3, lastError: "Bewertung fehlgeschlagen"
        )
        #expect(presentation.iconName == "wifi.slash")
        #expect(presentation.labelText == "Offline – Änderungen werden später synchronisiert")
    }
}
