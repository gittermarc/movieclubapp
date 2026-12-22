#if DEBUG && targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

/// Exercise the real opening and its published stores. The local sheet deliberately
/// waits to request the bytes until the original permission has been withdrawn.
@MainActor
@Suite(.serialized)
struct YearInReviewShareStoreTests {
    private typealias Club = YearInReviewHistory
    private typealias Sheet = YearInReviewShareProbe.Sheet

    @Test func repairStartsAndStopsAfterTheTapBeforeThePresenterCanMount() async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        setup.users.selectedUser = nil
        let model = setup.owner()
        defer { model.close() }
        model.start()
        _ = try await model.finishedSnapshot()
        let id = try model.openDefaultHistoryCard(.club)
        _ = try await model.generateTestPreview(cardID: id)
        let probe = YearInReviewShareProbe()
        probe.tap(model, cardID: id)
        try #require(probe.handoff.activeSessionID != nil)
        #expect(probe.presentations.isEmpty)
        setup.movies.isRepairingMovieCache = true
        setup.movies.isRepairingMovieCache = false
        _ = try await model.finishedSnapshot()
        try await dataSafetyEventually("Die unmontierte Reservierung muss ohne Dialogende verfallen.") {
            probe.handoff.activeSessionID == nil
        }
        #expect(probe.presentations.isEmpty)
        model.expectRetiredCard(id)
    }

    @Test func groupRoundTripCannotReviveAnAlreadyPresentedItem() async throws {
        try await roundTripGroup(.card)
    }

    @Test func theFirstStoryPullAfterAGroupRoundTripCannotUseThePriorActivation() async throws {
        try await roundTripGroup(.story)
    }

    private func roundTripGroup(_ geometry: YearInReviewCardGeometry) async throws {
        try await checkRevocation(.club, geometry: geometry) { setup, model, _, _ in
            let movies = setup.movies
            let initial = movies.ratingWriteContext
            setup.rig.fixture.persistence.flushPendingWritesForTesting()
            movies.activateGroup(id: "review-b", name: nil, refresh: false)
            setup.users.activate(context: movies.ratingWriteContext)
            movies.activateGroup(id: initial.groupId, name: nil, refresh: false)
            setup.users.activate(context: movies.ratingWriteContext)
            setup.users.selectedUser = Club.a
            #expect(movies.ratingWriteContext != initial)
            #expect(movies.currentGroupId == initial.groupId)
            await model.task?.value
            #expect(model.visiblePhase == .unavailable)
        }
    }

    @Test func switchingProfilesAndBackRevokesBothPerspectives() async throws {
        try await roundTripProfile(.card)
    }

    @Test func switchingProfilesAndBackRevokesTheHeldStoryProviderInBothPerspectives() async throws {
        try await roundTripProfile(.story)
    }

    private func roundTripProfile(_ geometry: YearInReviewCardGeometry) async throws {
        for perspective in [YearInReviewPerspective.club, .personal] {
            try await checkRevocation(perspective, geometry: geometry) { setup, model, id, _ in
                setup.users.selectedUser = Club.b
                setup.users.selectedUser = Club.a
                #expect(model.perspective == .club)
                model.expectRetiredCard(id)
            }
        }
    }

    @Test func restoringTheRosterCannotReleaseAnOldItemAtTheSameMovieRevision() async throws {
        try await checkRevocation(.personal) { setup, model, id, _ in
            let revision = setup.movies.libraryRevision
            setup.users.users = [Club.a, Club.c]
            setup.users.users = Club.members
            _ = try await model.finishedSnapshot()
            #expect(setup.movies.libraryRevision == revision)
            model.expectRetiredCard(id)
        }
    }

    @Test func eitherMovieListChangingBeforeTheFirstReadInvalidatesTheItem() async throws {
        for backlog in [false, true] {
            try await checkRevocation(.club) { setup, model, id, _ in
                let movies = setup.movies
                let revision = movies.libraryRevision
                let watched = movies.movies
                if backlog {
                    let collision = try #require(watched.first)
                    movies.backlogMovies = [collision]
                    movies.backlogMovies = []
                } else {
                    movies.movies = []
                    movies.movies = watched
                }
                let restored = try await model.finishedSnapshot()
                #expect(restored.report.libraryRevision != revision)
                #expect(restored.report.totals.filmCount == 5)
                model.expectRetiredCard(id)
            }
        }
    }

    @Test func cacheJournalAndRefreshAlignmentLossRemainRevokedAfterImmediateRecovery() async throws {
        enum Failure { case cache, journal, alignment }
        for failure in [Failure.cache, .journal, .alignment] {
            try await checkRevocation(.club) { setup, model, id, sheet in
                let movies = setup.movies
                let key = movies.groupKey(movies.currentGroupId)
                switch failure {
                case .cache: movies.cacheLoadErrors[key] = "Unlesbar"
                case .journal: movies.ratingRestoreErrors[key] = "Unlesbar"
                case .alignment: setup.users.activeRefreshContext = nil
                }
                // No display update or provider request occurs during the outage.
                movies.cacheLoadErrors.removeValue(forKey: key)
                movies.ratingRestoreErrors.removeValue(forKey: key)
                setup.users.activeRefreshContext = movies.ratingWriteContext
                expectDenied(sheet)
                model.expectRetiredCard(id)
            }
        }
    }

    @Test func theFirstPullRechecksTheDayAndZoneWithoutAShellNotification() async throws {
        for changeZone in [false, true] {
            try await checkRevocation(.personal) { setup, _, _, sheet in
                let before = setup.now
                let zone = setup.zone
                if changeZone {
                    setup.zone = try #require(TimeZone(identifier: "Europe/Berlin"))
                } else {
                    setup.now = Club.instant("2026-10-01T00:00:00Z")
                }
                expectDenied(sheet)
                setup.now = before
                setup.zone = zone
            }
        }
    }

    @Test func returningToTheYearOrPerspectiveCannotResumeAFormerShare() async throws {
        for changeYear in [false, true] {
            try await checkRevocation(.club) { _, model, id, _ in
                if changeYear {
                    model.select(year: 2025, generation: model.generation)
                    _ = try await model.finishedSnapshot()
                    model.select(year: 2026, generation: model.generation)
                    _ = try await model.finishedSnapshot()
                } else {
                    try await model.openPersonalYear()
                    model.select(perspective: .club, generation: model.generation)
                }
                model.expectRetiredCard(id)
                #expect(model.snapshot?.report.year == 2026)
                #expect(model.perspective == .club)
            }
        }
    }

    @Test func anEquivalentNewRenderingInTheSameEditorCannotAuthorizeTheOldItem() async throws {
        try await checkRevocation(.club) { _, model, id, _ in
            let original = try #require(model.cardPreview.result)
            model.setCardOption(.genre, enabled: false, cardID: id)
            model.setCardOption(.genre, enabled: true, cardID: id)
            model.expectIdlePreview()
            let replacement = try await model.generateTestPreview(cardID: id)
            #expect(model.cardID == id)
            #expect(replacement !== original)
            #expect(replacement.text == original.text)
        }
    }

    private func checkRevocation(
        _ perspective: YearInReviewPerspective,
        geometry: YearInReviewCardGeometry = .card,
        change: @MainActor (YearInReviewModelSetup, YearInReviewModel, UUID, Sheet) async throws -> Void
    ) async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        setup.users.selectedUser = Club.a
        let model = setup.owner()
        defer { model.close() }
        model.start()
        _ = try await model.finishedSnapshot()
        if perspective == .personal { try await model.openPersonalYear() }
        let id = try model.openDefaultHistoryCard(perspective)
        if geometry == .story { model.setCardGeometry(.story, cardID: id) }
        let visible = try await model.generateTestPreview(cardID: id)
        let share = try #require(model.previewControls(cardID: id).sharing)
        #expect(share.ticket.geometry == geometry && visible.geometry == geometry)
        #expect(share.ticket.current(in: share.session) === visible)
        let probe = YearInReviewShareProbe()
        probe.tap(model, cardID: id)
        try await dataSafetyEventually("Die lokale Freigabe muss montiert sein.") { !probe.presentations.isEmpty }
        let sheet = try #require(probe.presentations.first)
        let reservation = try #require(probe.handoff.activeSessionID)
        let provider = try sheet.pngProvider()
        try await change(setup, model, id, sheet)
        expectDenied(sheet)
        #expect(share.ticket.current(in: share.session) == nil)
        let payload = await YearInReviewShareProbe.pullPNG(provider)
        #expect(payload == nil)
        try await dataSafetyEventually("Die ungültige Freigabe muss schließen.") { sheet.dismissCount > 0 }
        #expect(sheet.dismissCount == 1)
        #expect(probe.handoff.activeSessionID == reservation)
        sheet.events.didDismiss()
        try await dataSafetyEventually("Nur das tatsächliche Ende gibt das Fenster frei.") {
            probe.handoff.activeSessionID == nil
        }
        expectDenied(sheet)
        #expect(probe.presentations.count == 1)
    }

    private func expectDenied(_ sheet: Sheet) {
        let denied = sheet.item.read() == nil
        #expect(denied)
    }
}
#endif
