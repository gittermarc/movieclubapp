#if targetEnvironment(simulator)
import Foundation
internal import SwiftUI
import Testing
@testable import filmfreaks

@MainActor
struct YearInReviewClubHandoffTests {
    private typealias Club = YearInReviewHistory

    @Test func aFailedCheckpointKeepsTheEditorAndRetryStillWaitsForBothDismissals() async throws {
        let fixture = try YearInReviewEntryFixture()
        defer { fixture.cleanup() }
        try await fixture.stores.prepare()
        let request = try fixture.request()
        try fixture.mountEditor()
        fixture.submit(request, holdSheet: true)
        try await fixture.waitForCheckpoint()
        #expect(fixture.shell.yearInReviewOpening == nil)
        fixture.finishCheckpoint(false)
        try await dataSafetyEventually("Die fehlgeschlagene Sicherung muss den Editor halten.") {
            fixture.coordinator.checkpointFailed
        }
        #expect(fixture.dismissals == 0)
        #expect(fixture.shell.selectedTab == .club)
        fixture.coordinator.retry()
        try await fixture.waitForCheckpoint()
        fixture.finishCheckpoint(true)
        try await dataSafetyEventually("Der Editor muss sein Schließen anfordern.") {
            fixture.dismissals == 1
        }
        #expect(fixture.sheetOperation == nil)
        #expect(fixture.shell.yearInReviewOpening == nil)
        fixture.coordinator.didDismiss(id: fixture.editorID)
        #expect(fixture.sheetOperation != nil)
        #expect(fixture.shell.selectedTab == .club)
        fixture.dismissSheet()
        #expect(fixture.shell.selectedTab == .stats)
        #expect(fixture.shell.yearInReviewOpening?.context == request.context.writeContext)
        #expect(fixture.shell.statsPath.count == 1)
    }

    @Test func aProfileRoundTripDuringTheCheckpointCannotCloseTheEditor() async throws {
        let fixture = try YearInReviewEntryFixture()
        defer { fixture.cleanup() }
        try await fixture.stores.prepare()
        let request = try fixture.request()
        try fixture.mountEditor()
        fixture.submit(request)
        try await fixture.waitForCheckpoint()
        fixture.stores.users.selectedUser = Club.b
        fixture.stores.users.selectedUser = Club.a
        fixture.finishCheckpoint(true)
        try await dataSafetyEventually("Die alte Profilaktion muss vor dem Schließen verfallen.") {
            !fixture.coordinator.isTransitioning
        }
        #expect(!fixture.coordinator.hasPendingRequest)
        #expect(fixture.coordinator.activeSessionID == fixture.editorID)
        #expect(fixture.dismissals == 0)
        #expect(fixture.shell.feedbackMessage != nil)
        #expect(fixture.shell.selectedTab == .club)
        #expect(fixture.shell.yearInReviewOpening == nil)
        fixture.coordinator.didDismiss(id: fixture.editorID)
        #expect(fixture.shell.statsPath.isEmpty)
    }

    @Test func lossOfReadAccessWhileTheEditorDisappearsRejectsTheAction() async throws {
        let fixture = try YearInReviewEntryFixture()
        defer { fixture.cleanup() }
        try await fixture.stores.prepare()
        try fixture.mountEditor()
        fixture.submit(try fixture.request(), holdSheet: true)
        try await fixture.waitForCheckpoint()
        fixture.finishCheckpoint(true)
        try await dataSafetyEventually("Das Schließen muss angefordert sein.") { fixture.dismissals == 1 }
        let movies = fixture.stores.movies
        let key = movies.groupKey(movies.currentGroupId)
        movies.ratingRestoreErrors[key] = "Unlesbar"
        fixture.coordinator.didDismiss(id: fixture.editorID)
        #expect(fixture.sheetOperation == nil)
        #expect(fixture.shell.feedbackMessage == ClubHomeSourceState.yearInReviewUnavailable)
        #expect(fixture.shell.selectedTab == .club)
        #expect(fixture.shell.statsPath.isEmpty)
    }

    @Test func profileOrGroupReactivationDuringRootDismissalRetiresTheOriginalAction() async throws {
        let fixture = try YearInReviewEntryFixture()
        defer { fixture.cleanup() }
        try await fixture.stores.prepare()
        let stores = fixture.stores
        fixture.submit(try fixture.request(), holdSheet: true)
        #expect(fixture.sheetOperation != nil)
        stores.users.selectedUser = Club.b
        stores.users.selectedUser = Club.a
        fixture.dismissSheet()
        #expect(fixture.shell.feedbackMessage != nil)
        #expect(fixture.shell.statsPath.isEmpty)
        fixture.shell.feedbackMessage = nil
        try await stores.settled()
        let original = try fixture.request()
        fixture.submit(original, holdSheet: true)
        #expect(fixture.sheetOperation != nil)
        let movies = stores.movies
        for group in ["club-b", "club-a"] {
            movies.activateGroup(id: group, name: nil, refresh: false)
            stores.users.activate(context: movies.ratingWriteContext)
            fixture.shell.activate(context: movies.ratingWriteContext)
        }
        fixture.dismissSheet()
        #expect(fixture.shell.feedbackMessage != nil)
        #expect(fixture.shell.statsPath.isEmpty)
        #expect(fixture.shell.selectedTab == .club)
        #expect(movies.ratingWriteContext != original.context.writeContext)
    }

    @Test func newerWindowNavigationSupersedesAnActionWaitingForTheSheet() async throws {
        let fixture = try YearInReviewEntryFixture()
        defer { fixture.cleanup() }
        try await fixture.stores.prepare()
        fixture.submit(try fixture.request(), holdSheet: true)
        #expect(fixture.sheetOperation != nil)
        fixture.coordinator.request { fixture.shell.selectedTab = .movies }
        fixture.dismissSheet()
        #expect(fixture.shell.selectedTab == .movies)
        #expect(fixture.shell.yearInReviewOpening == nil)
    }
}
#endif
