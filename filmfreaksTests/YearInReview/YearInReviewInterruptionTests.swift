#if DEBUG && targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

/// Hold actual work past the original authorization. Labels and the visible
/// selection are deliberately identical again when the gate is released.
@MainActor
@Suite(.serialized)
struct YearInReviewInterruptionTests {
    private typealias Club = YearInReviewHistory

    @Test func equalNamedProfilesCannotReplaceTheSharedPreviewWithALateRendering() async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        let other = User(id: Club.b.id, name: Club.a.name)
        setup.users.users = [Club.a, other, Club.c]
        setup.users.selectedUser = Club.a
        let model = setup.owner()
        defer { model.close() }
        model.start()
        _ = try await model.finishedSnapshot()
        let first = try await model.openPersonalYear()
        #expect(first.report.filmCount == 4)
        let previous = try model.chooseHistoryCardExtras(.personal)
        let drawing = YearInReviewPreviewProbe()
        defer { drawing.gate.release() }
        let held = try await drawing.holdFirst(in: model, cardID: previous)
        let oldControls = model.previewControls(cardID: previous)
        #expect(oldControls.sharing == nil)

        setup.users.selectedUser = other
        #expect(held.isCancelled && model.perspective == .club)
        model.expectRetiredCard(previous)
        let second = try await model.openPersonalYear()
        #expect(model.profile?.name == Club.a.name)
        #expect(second.report.memberID == Club.b.id && second.report.filmCount == 3)
        #expect(second.report.average == 9)
        setup.users.selectedUser = Club.a
        let restored = try await model.openPersonalYear()
        #expect(restored.report == first.report)
        let current = try model.openDefaultHistoryCard(.personal)
        let preview = try await model.generateTestPreview(cardID: current)
        #expect(!preview.text.contains("Flut"))
        let probe = YearInReviewShareProbe()
        probe.tap(model, cardID: current)
        let sheet = try await probe.mounted()
        defer { sheet.events.didDismiss() }
        let attempt = try #require(probe.handoff.activeSessionID)

        drawing.gate.release()
        await held.value
        oldControls.discard()
        oldControls.generate()
        probe.tap(model, cardID: previous)
        #expect(drawing.gate.hasFinished && drawing.inputs.count == 2)
        #expect(model.cardPreview.result === preview && model.cardID == current)
        #expect(probe.handoff.activeSessionID == attempt && probe.factoryCount == 1)
        let sameBytes = sheet.item.read() == preview.png
        #expect(sameBytes && sheet.dismissCount == 0)
    }

    @Test func sameGroupAndProfileNamesCannotReopenAPendingPNGReadAfterReactivation() async throws {
        try await reactivateBeforeRead(.card)
    }

    @Test func aHeldStoryReadCannotAdoptAReactivatedGroupWithTheSameProfileAndTitle() async throws {
        try await reactivateBeforeRead(.story)
    }

    private func reactivateBeforeRead(_ geometry: YearInReviewCardGeometry) async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        let movies = setup.movies
        let users = setup.users
        let name = "Kinorunde"
        movies.currentGroupName = name
        users.selectedUser = Club.a
        setup.rig.fixture.persistence.flushPendingWritesForTesting()
        let initialContext = movies.ratingWriteContext
        let initialMembers = users.groupActivationID
        let gate = SnapshotBuildTestGate()
        defer { gate.release() }
        let original = setup.owner()
        defer { original.close() }
        original.start()
        _ = try await original.finishedSnapshot()
        try await original.openPersonalYear()
        let card = try original.chooseHistoryCardExtras(.personal)
        #expect(original.cardGeometry == .card)
        if geometry == .story { original.setCardGeometry(.story, cardID: card) }
        let before = try await original.generateTestPreview(cardID: card)
        #expect(before.geometry == geometry)
        let probe = YearInReviewShareProbe()
        probe.tap(original, cardID: card)
        let sheet = try await probe.mounted()
        defer { sheet.events.didDismiss() }
        let provider = try sheet.pngProvider()
        let held = Task { @MainActor in
            await gate.wait()
            let delayed = await YearInReviewShareProbe.pullPNG(provider)
            let denied = sheet.item.read() == nil
            return delayed == nil && denied
        }
        try await dataSafetyEventually("Der erste Datenabruf muss noch ausstehen.") { gate.isHolding }

        movies.activateGroup(id: "review-b", name: name, refresh: false)
        users.activate(context: movies.ratingWriteContext)
        let other = User(id: Club.id(220), name: Club.a.name)
        users.users = [other]
        users.selectedUser = other
        #expect(movies.currentGroupId != initialContext.groupId && movies.currentGroupName == name)
        #expect(users.selectedUser?.name == Club.a.name && users.selectedUser?.id != Club.a.id)
        movies.activateGroup(id: initialContext.groupId, name: name, refresh: false)
        users.activate(context: movies.ratingWriteContext)
        users.users = Club.members
        users.selectedUser = Club.a
        #expect(movies.currentGroupId == initialContext.groupId && movies.currentGroupName == name)
        #expect(initialContext != movies.ratingWriteContext && users.groupActivationID != initialMembers)
        await original.task?.value
        #expect(original.visiblePhase == .unavailable)
        original.expectRetiredCard(card)

        let current = setup.owner()
        defer { current.close() }
        current.start()
        _ = try await current.finishedSnapshot()
        try await current.openPersonalYear()
        let next = try current.chooseHistoryCardExtras(.personal)
        #expect(current.cardGeometry == .card && next != card)
        if geometry == .story { current.setCardGeometry(.story, cardID: next) }
        let after = try await current.generateTestPreview(cardID: next)
        #expect(after.geometry == geometry)
        #expect(before !== after && before.text == after.text)
        gate.release()
        let denied = await held.value
        #expect(denied && gate.hasFinished)
        try await dataSafetyEventually("Die alte Freigabe muss das Schließen angefordert haben.") {
            sheet.dismissCount > 0
        }
        #expect(probe.handoff.activeSessionID != nil && sheet.dismissCount == 1)
        sheet.events.didDismiss()
        #expect(probe.handoff.activeSessionID == nil)
        probe.tap(current, cardID: next)
        let fresh = try await probe.mounted(1)
        defer { fresh.events.didDismiss() }
        sheet.events.complete(.failed)
        sheet.events.didDismiss()
        let authorized = try fresh.pngProvider()
        let delivered = await YearInReviewShareProbe.pullPNG(authorized)
        let identical = delivered == after.png
        #expect(identical)
        let sameBytes = fresh.item.read() == after.png
        #expect(sameBytes && fresh.dismissCount == 0 && !current.cardSession.preview.share.failed)
    }
}
#endif
