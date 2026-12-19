#if targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct YearInReviewCardLifecycleTests {
    private typealias Club = YearInReviewHistory

    @Test func closeAndReopenResetBothPermissionsAndRejectCallbacksFromTheOldEditor() async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        setup.users.selectedUser = Club.a
        let probe = YearInReviewProfileProbe()
        let model = setup.owner(work: probe.work())
        defer { model.close() }
        model.start()
        let initial = try await model.finishedSnapshot()
        for perspective in [YearInReviewPerspective.club, .personal] {
            if perspective == .personal { try await model.openPersonalYear() }
            let openingAction = model.generation
            let previous = try model.chooseHistoryCardExtras(perspective)
            let authorized = try #require(model.cardEditor)
            model.openCard(generation: openingAction)
            #expect(model.cardID == previous)
            model.setCardOption(.genre, enabled: true, cardID: previous)
            #expect(model.cardEditor?.content == authorized.content)
            model.closeCard(cardID: previous)
            model.openCard(generation: openingAction)
            model.expectRetiredCard(previous)
            #expect(model.perspective == perspective)
            #expect(model.snapshot == initial)
            let current = try model.openDefaultHistoryCard(perspective)
            #expect(current != previous)
            model.setCardOption(.title, enabled: true, cardID: previous)
            model.setCardOption(.average, enabled: true, cardID: previous)
            model.closeCard(cardID: previous)
            #expect(model.cardID == current)
            let fresh = try #require(model.cardEditor)
            #expect(!fresh.isSelected(.title))
            #expect(!fresh.isSelected(.average))
            model.closeCard(cardID: current)
        }
        #expect(probe.shared.indexes.value == 1)
        #expect(probe.shared.reports.value == 1)
        #expect(probe.personal.value == 1)
        #expect(setup.movies.libraryRevision == initial.report.libraryRevision)
        #expect(setup.rig.fixture.loader.requestedGroups.isEmpty)
        #expect(setup.rig.fixture.cloud.sent.isEmpty)
    }

    @Test func changingYearAndReturningNeverRestoresPersonalPermissions() async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        setup.users.selectedUser = Club.a
        let model = setup.owner()
        defer { model.close() }
        model.start()
        _ = try await model.finishedSnapshot()
        try await model.openPersonalYear()
        let first = try model.chooseHistoryCardExtras(.personal)
        let stale = model.generation
        model.select(year: 2025, generation: stale)
        model.expectRetiredCard(first)
        _ = try await model.finishedSnapshot()
        model.openCard(generation: model.generation)
        let earlier = try #require(model.cardEditor)
        let previous = try #require(model.cardID)
        #expect(earlier.content.year == 2025)
        #expect(earlier.content.perspective == .personal)
        #expect(!earlier.isSelected(.average))
        #expect(!earlier.isSelected(.title))
        #expect(earlier.titleCandidate == "Strand")
        model.setCardOption(.title, enabled: true, cardID: previous)
        #expect(model.cardEditor?.isSelected(.title) == true)
        model.select(year: 2026, generation: model.generation)
        _ = try await model.finishedSnapshot()
        model.openCard(generation: stale)
        model.expectRetiredCard(first)
        model.expectRetiredCard(previous)
        let fresh = try model.openDefaultHistoryCard(.personal)
        #expect(fresh != first && fresh != previous)
    }

    @Test func anOutstandingPersonalReportCannotFallBackToAClubCard() async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        setup.users.selectedUser = Club.a
        let gate = SnapshotBuildTestGate()
        defer { gate.release() }
        let model = setup.owner(work: YearInReviewProfileProbe().work(holding: gate))
        defer { model.close() }
        model.start()
        _ = try await model.finishedSnapshot()
        let club = try model.chooseHistoryCardExtras(.club)
        model.select(perspective: .personal, generation: model.generation)
        try await dataSafetyEventually("Die persönliche Berechnung muss noch ausstehen.") { gate.isHolding }
        #expect(!model.canOpenCard)
        model.openCard(generation: model.generation)
        model.expectRetiredCard(club)
        // The outstanding profile still belongs to the retained review.
        model.leaveCardTarget()
        gate.release()
        _ = try await model.finishedSnapshot()
        let mine = try model.chooseHistoryCardExtras(.personal)
        model.select(perspective: .club, generation: model.generation)
        model.expectRetiredCard(mine)
        let current = try model.openDefaultHistoryCard(.club)
        #expect(current != club && current != mine)
    }

    @Test func missingOwnContributionsAndEmptyYearsBlockTheAction() async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        setup.users.selectedUser = Club.c
        let model = setup.owner()
        defer { model.close() }
        model.start()
        _ = try await model.finishedSnapshot()
        model.select(year: 2025, generation: model.generation)
        _ = try await model.finishedSnapshot()
        #expect(model.canOpenCard)
        let mine = try await model.openPersonalYear()
        #expect(mine.report.filmCount == 0)
        #expect(!model.canOpenCard)
        model.openCard(generation: model.generation)
        #expect(model.cardEditor == nil)
        #expect(model.cardID == nil)
        model.select(perspective: .club, generation: model.generation)
        setup.movies.movies = []
        let empty = try await model.finishedSnapshot()
        #expect(empty.report.totals.filmCount == 0)
        #expect(!model.canOpenCard)
        model.openCard(generation: model.generation)
        #expect(model.cardEditor == nil)
        #expect(model.cardID == nil)
    }
}
#endif
