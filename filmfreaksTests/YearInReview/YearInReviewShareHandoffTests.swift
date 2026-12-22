#if DEBUG && targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

@MainActor
@Suite(.serialized)
struct YearInReviewShareHandoffTests {
    @Test func pushWaitsForShareDismissalAndADurableDraftRetryInTheOtherWindow() async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        setup.users.selectedUser = YearInReviewHistory.a
        let model = setup.owner()
        defer { model.close() }
        model.start()
        let card = try await preparedCard(model)
        let probe = YearInReviewShareProbe()
        let rating = AppRatingHandoffCoordinator()
        let inbox = AppPushInbox()
        let local = UUID(), remote = UUID()
        inbox.handoffs.register(windowID: local, coordinator: probe.handoff)
        inbox.handoffs.register(windowID: remote, coordinator: rating)
        defer {
            inbox.handoffs.unregister(windowID: local)
            inbox.handoffs.unregister(windowID: remote)
        }
        let disk = RatingDraftTestFileAccess()
        let dismissals = TestEventCounter()
        let flow = try await mountRating(setup, disk: disk, handoff: rating, dismissals: dismissals)
        let key = try #require(flow.editor.context?.key)
        disk.failWrites = true
        flow.editor.editComment("Privater Entwurf")

        probe.tap(model, cardID: card)
        try await dataSafetyEventually("Die lokale Freigabe wurde nicht montiert.") { !probe.presentations.isEmpty }
        let sheet = try #require(probe.presentations.first)
        let token = try #require(probe.handoff.activeSessionID)
        #expect(!rating.hasPendingRequest && !rating.isTransitioning)
        #expect(rating.activeSessionID == flow.request.id)
        #expect(!rating.checkpointFailed && dismissals.value == 0)

        let request = try #require(inbox.enqueue(groupID: "review-a"))
        #expect(inbox.claim(windowID: local, isReady: true) == request)
        let openings = TestEventCounter()
        let accepted = inbox.handoffForPush(request: request, windowID: local, then: {
            openings.increment()
            inbox.complete(requestID: request.id, windowID: local)
        }, onCancel: { Issue.record("Der angenommene Push ging verloren.") })
        try #require(accepted)
        try await dataSafetyEventually("Der Push muss beide Fenster erreichen.") {
            rating.checkpointFailed && sheet.dismissCount == 1
        }
        #expect(sheet.item.read() == nil)
        sheet.events.complete(.cancelled)
        probe.handoff.cancelUnpresented(id: token)
        #expect(probe.handoff.activeSessionID == token)
        #expect(rating.hasPendingRequest && flow.editor.canEdit)
        #expect(flow.editor.errorMessage != nil && dismissals.value == 0)
        #expect(disk.writes == 0 && openings.value == 0)
        #expect(inbox.claim(windowID: remote, isReady: true) == nil)

        let lastEdit = "Letzte Eingabe vor dem erneuten Sichern"
        flow.editor.editComment(lastEdit)
        disk.failWrites = false
        rating.retry()
        try await dismissals.wait()
        let stored = try await setup.rig.fixture.makeFlowDraftStore().load(key: key)
        #expect(stored?.content.comment == lastEdit)
        #expect(stored?.revision == flow.editor.draftRevision)
        #expect(setup.movies.pendingRatingChangesCount == 0)
        #expect(setup.rig.fixture.cloud.sent.isEmpty)
        flow.didDisappear()
        rating.didDismiss(id: flow.request.id)
        #expect(openings.value == 0 && inbox.pendingCount == 1)
        #expect(probe.handoff.activeSessionID == token)
        sheet.events.didDismiss()
        try await openings.wait()
        sheet.events.didDismiss()
        #expect(openings.value == 1 && inbox.pendingCount == 0)
        #expect(probe.handoff.activeSessionID == nil && rating.activeSessionID == nil)
    }

    @Test func aRatingAndItsFailedCheckpointKeepTheirWindowWhenShareIsTapped() async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        setup.users.selectedUser = YearInReviewHistory.a
        let model = setup.owner()
        defer { model.close() }
        model.start()
        let card = try await preparedCard(model)
        let probe = YearInReviewShareProbe()
        let disk = RatingDraftTestFileAccess()
        let dismissals = TestEventCounter()
        let flow = try await mountRating(setup, disk: disk, handoff: probe.handoff, dismissals: dismissals)
        disk.failWrites = true
        flow.editor.editComment("Noch nicht gesichert")
        probe.tap(model, cardID: card)
        #expect(!probe.handoff.hasPendingRequest && !probe.handoff.isTransitioning)
        #expect(probe.handoff.activeSessionID == flow.request.id)
        let opens = TestEventCounter()
        let revision = UUID()
        probe.handoff.request({ opens.increment() }, id: revision)
        try await dataSafetyEventually("Das Rating muss auf erneutes Sichern warten.") {
            probe.handoff.checkpointFailed
        }
        probe.tap(model, cardID: card)
        #expect(probe.handoff.checkpointFailed && probe.handoff.hasPendingRequest)
        #expect(probe.handoff.navigationRevision == revision)
        #expect(probe.handoff.activeSessionID == flow.request.id)
        #expect(probe.presentations.isEmpty && dismissals.value == 0)
        disk.failWrites = false
        probe.handoff.retry()
        try await dismissals.wait()
        #expect(opens.value == 0)
        flow.didDisappear()
        probe.handoff.didDismiss(id: flow.request.id)
        #expect(opens.value == 1 && probe.presentations.isEmpty)
        #expect(probe.handoff.activeSessionID == nil)
    }

    @Test func aPersonalReminderCancelsAnUnmountedShareReservation() async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        let model = setup.owner()
        defer { model.close() }
        model.start()
        let card = try await preparedCard(model)
        let probe = YearInReviewShareProbe()
        let inbox = AppPushInbox()
        let window = UUID()
        inbox.handoffs.register(windowID: window, coordinator: probe.handoff)
        defer { inbox.handoffs.unregister(windowID: window) }
        let event = MovieNightReminderPlannerTestSupport.event()
        let payload = MovieNightReminderPayload(groupID: event.groupId, eventID: event.id,
            recipientID: MovieNightReminderPlannerTestSupport.member, choiceID: UUID(),
            scheduleGeneration: 1, term: try event.termIdentity())
        let origin = try #require(MovieNightReminderOpeningContext(requestID: payload.requestID, payload: payload))
        let openings = TestEventCounter()
        probe.tap(model, cardID: card)
        // No suspension between reservation and the reminder's claim.
        try #require(probe.handoff.activeSessionID != nil)
        let request = try #require(inbox.enqueuePersonalReminder(origin))
        #expect(inbox.claim(windowID: window, isReady: true) == request)
        let admitted = inbox.handoffForPush(request: request, windowID: window, then: {
            openings.increment()
            inbox.complete(requestID: request.id, windowID: window)
        }, onCancel: { Issue.record("Die Erinnerung darf nicht verloren gehen.") })
        try #require(admitted)
        try await openings.wait()
        #expect(probe.presentations.isEmpty)
        #expect(probe.handoff.activeSessionID == nil && !probe.handoff.hasPendingRequest)
        #expect(inbox.enqueuePersonalReminder(origin) == nil)
        #expect(openings.value == 1 && inbox.pendingCount == 0)
    }

    @Test func aNewClubRequestWaitsForTheMountedShareToActuallyDismiss() async throws {
        try await replaceClubOpening(geometry: .card)
    }

    @Test func aNewClubRequestRevokesTheStoryProviderAndStartsAgainAtFourByFive() async throws {
        try await replaceClubOpening(geometry: .story)
    }

    private func replaceClubOpening(geometry: YearInReviewCardGeometry) async throws {
        let fixture = try YearInReviewEntryFixture()
        defer { fixture.cleanup() }
        try await fixture.stores.prepare()
        let probe = YearInReviewShareProbe()
        let entry = YearInReviewClubHandoff(navigation: fixture.shell, home: fixture.stores.home,
                                             movies: fixture.stores.movies)
        entry.start(try fixture.request(), using: probe.handoff) { open in open() }
        let old = try #require(fixture.shell.yearInReviewOpening)
        let started = old.start(movies: fixture.stores.movies, users: fixture.stores.users, clock: fixture.clock)
        let model = try #require(started)
        let card = try await preparedCard(model, geometry: geometry)
        let previous = try #require(model.previewControls(cardID: card).sharing)
        #expect(previous.ticket.geometry == geometry)
        probe.tap(model, cardID: card)
        try await dataSafetyEventually("Die Vorschau benötigt einen montierten Empfänger.") {
            !probe.presentations.isEmpty
        }
        let sheet = try #require(probe.presentations.first)
        let provider = try sheet.pngProvider()
        let reserved = try #require(probe.handoff.activeSessionID)
        entry.start(try fixture.request(), using: probe.handoff) { open in open() }
        try await dataSafetyEventually("Der Clubaufruf muss die Freigabe schließen.") {
            sheet.dismissCount == 1
        }
        #expect(fixture.shell.yearInReviewOpening === old)
        let delayed = await YearInReviewShareProbe.pullPNG(provider)
        #expect(delayed == nil && probe.handoff.activeSessionID == reserved)
        #expect(sheet.item.read() == nil)
        sheet.events.didDismiss()
        try await dataSafetyEventually("Der neue Clubaufruf muss nach dem Schließen starten.") {
            fixture.shell.yearInReviewOpening?.id != old.id
        }
        let fresh = try #require(fixture.shell.yearInReviewOpening)
        #expect(fresh !== old && old.model == nil)
        #expect(model.cardPreview.result == nil && model.cardID == nil)
        #expect(probe.handoff.activeSessionID == nil)
        sheet.events.complete(.cancelled)
        #expect(fixture.shell.yearInReviewOpening === fresh)
        let restarted = fresh.start(movies: fixture.stores.movies, users: fixture.stores.users, clock: fixture.clock)
        let current = try #require(restarted)
        _ = try await current.finishedSnapshot()
        let next = try current.openDefaultHistoryCard(.club)
        #expect(next != card && current.cardGeometry == .card)
        current.expectIdlePreview()
        #expect(current.previewControls(cardID: next).sharing == nil)
        let denied = await YearInReviewShareProbe.pullPNG(provider)
        #expect(denied == nil && previous.ticket.current(in: previous.session) == nil)
        #expect(probe.presentations.count == 1 && probe.handoff.activeSessionID == nil)
    }

    private func preparedCard(_ model: YearInReviewModel, geometry: YearInReviewCardGeometry = .card) async throws -> UUID {
        _ = try await model.finishedSnapshot()
        let card = try model.openDefaultHistoryCard(.club)
        #expect(model.cardGeometry == .card)
        if geometry == .story { model.setCardGeometry(.story, cardID: card) }
        let shown = try await model.generateTestPreview(cardID: card)
        #expect(shown.geometry == geometry)
        return card
    }

    private func mountRating(_ setup: YearInReviewModelSetup, disk: RatingDraftTestFileAccess,
                             handoff: AppRatingHandoffCoordinator, dismissals: TestEventCounter) async throws
        -> MovieRatingFlowSession {
        let fixture = setup.rig.fixture
        let drafts = RatingDraftStore(rootURL: fixture.rootURL, fileAccess: disk, timing: fixture.clock, debounce: 600)
        let request = MovieRatingFlowRequest(movieId: YearInReviewHistory.id(15),
            writeContext: setup.movies.ratingWriteContext, entry: .ownRating)
        let flow = MovieRatingFlowSession(request: request, draftStore: drafts)
        await flow.activate(movieStore: setup.movies, userStore: setup.users)
        try #require(flow.editor.canEdit)
        let registered = handoff.register(id: request.id, close: { await flow.checkpointForNavigation() },
                                           dismiss: { dismissals.increment() })
        try #require(registered)
        return flow
    }
}
#endif
