import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct SettingsSyncSnapshotTests {
    @Test func matchingCurrentGroupIncludesMovieAndMemberStatusExactlyOnce() {
        let snapshot = makeSnapshot(groupID: " group-A ", memberGroupID: "group-A")

        #expect(snapshot.groupName == "Filmclub")
        #expect(snapshot.groupID == "group-A")
        #expect(snapshot.status.isSyncing)
        #expect(snapshot.status.pendingChangesCount == 5)
        #expect(snapshot.status.lastError == "Filmfehler\nMitgliederfehler")
        #expect(snapshot.status.lastSyncAt == Date(timeIntervalSince1970: 200))
    }

    @Test func anotherGroupsMemberStatusIsNotAttributedToTheCurrentGroup() {
        let snapshot = makeSnapshot(groupID: "group-A", memberGroupID: "group-B")

        #expect(snapshot.groupID == "group-A")
        #expect(!snapshot.status.isSyncing)
        #expect(snapshot.status.pendingChangesCount == 2)
        #expect(snapshot.status.lastError == "Filmfehler")
        #expect(snapshot.status.lastSyncAt == Date(timeIntervalSince1970: 100))
    }

    @Test func cloudGroupWithoutNameRetainsItsExactIdentifier() {
        let snapshot = makeSnapshot(groupID: "group-A", groupName: " \n", memberGroupID: "group-A")

        #expect(snapshot.groupName == "Gruppe")
        #expect(snapshot.groupID == "group-A")
    }

    @Test func localCollectionDoesNotDisplayAnOldCloudGroupNameOrMemberStatus() {
        let snapshot = makeSnapshot(groupID: "  ", groupName: "Alte Cloudgruppe", memberGroupID: "group-A")

        #expect(snapshot.groupName == "Lokale Sammlung")
        #expect(snapshot.groupID == nil)
        #expect(snapshot.status.pendingChangesCount == 2)
        #expect(snapshot.status.lastError == "Filmfehler")
    }

    @Test func longMultilineErrorsReachPresentationWithoutShorteningOrInventedDiagnostics() {
        let error = """
        Die Aktualisierung der Sammlung ist fehlgeschlagen.
        Dienst: CloudKit
        Vorgang: Datensätze lesen
        Gruppe: group-A
        Vorhandene Fehlermeldung: Verbindung unterbrochen.
        """
        let snapshot = SettingsSyncSnapshot.make(
            groupID: "group-A", groupName: "Filmclub", memberGroupID: "group-A",
            isMovieSyncing: false, moviePendingCount: 2,
            movieError: error, movieLastSyncAt: nil,
            isMemberSyncing: false, memberPendingCount: 0,
            memberError: nil, memberLastSyncAt: nil
        )
        let presentation = SettingsSyncStatusPresentation.make(
            isOffline: true, isSyncingNow: snapshot.status.isSyncing,
            lastCloudSyncError: snapshot.status.lastError,
            pendingCloudChangesCount: snapshot.status.pendingChangesCount,
            lastCloudSyncAt: snapshot.status.lastSyncAt
        )

        #expect(presentation.statusText == "Offline")
        #expect(presentation.errorText == error)
        #expect(presentation.pendingText == "2")
    }

    private func makeSnapshot(
        groupID: String?,
        groupName: String? = " Filmclub ",
        memberGroupID: String?
    ) -> SettingsSyncSnapshot {
        SettingsSyncSnapshot.make(
            groupID: groupID, groupName: groupName, memberGroupID: memberGroupID,
            isMovieSyncing: false, moviePendingCount: 2,
            movieError: "Filmfehler", movieLastSyncAt: Date(timeIntervalSince1970: 100),
            isMemberSyncing: true, memberPendingCount: 3,
            memberError: "Mitgliederfehler", memberLastSyncAt: Date(timeIntervalSince1970: 200)
        )
    }
}
