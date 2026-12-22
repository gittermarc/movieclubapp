#if DEBUG && targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

@MainActor
@Suite(.serialized)
struct YearInReviewCoverShareTests {
    @Test func sameTextDifferentMotifsRequireFreshPreviewAndShareIdentities() async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        let source = YearInReviewCoverProbe()
        let model = try await source.open(setup)
        defer { model.close() }
        _ = try await model.openPersonalYear()
        let card = try model.chooseHistoryCardExtras(.personal)
        let content = try #require(model.cardEditor?.content)
        let cinema = try await model.generateTestPreview(cardID: card)
        let initial = model.previewControls(cardID: card)
        let old = try #require(initial.sharing)
        #expect(!cinema.hasCover && source.reads.isEmpty)
        #expect(old.ticket.current(in: old.session) === cinema)
        initial.discard()
        let editor = model.previewControls(cardID: card)
        let cover = try #require(editor.cover)
        cover.set(true)
        editor.generate()
        model.expectIdlePreview()
        #expect(model.cardEditor?.content == content && model.cardEditor?.isAtLimit == true)
        let illustrated = try await model.generateTestPreview(cardID: card)
        let fresh = model.previewControls(cardID: card)
        let approved = try #require(fresh.sharing)
        #expect(illustrated.hasCover && illustrated.text == cinema.text)
        let differentPixels = illustrated.png != cinema.png
        #expect(differentPixels)
        #expect(old.ticket.current(in: old.session) == nil)
        #expect(approved.ticket.current(in: approved.session) === illustrated)
        let local = YearInReviewShareProbe()
        local.tap(model, cardID: card)
        let sheet = try await local.mounted()
        let identical = sheet.item.read() == illustrated.png
        #expect(identical && sheet.item.filename == "Filmjahr-2026.png")
        #expect(source.reads.count == 1)
        fresh.discard()
        #expect(sheet.item.read() == nil)
        sheet.events.didDismiss()
        let change = try #require(model.coverControl(cardID: card))
        change.set(false)
        let again = try await model.generateTestPreview(cardID: card)
        initial.discard()
        fresh.discard()
        #expect(!again.hasCover && again.text == cinema.text && model.cardPreview.result === again)
        #expect(old.ticket.current(in: old.session) == nil && approved.ticket.current(in: approved.session) == nil)
        #expect(source.reads.count == 1 && source.remote == 0)
    }

    @Test func revocationStopsAnAlreadyMountedProviderAndRequiresAnExplicitCorrection() async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        let source = YearInReviewCoverProbe()
        let model = try await source.open(setup)
        defer { model.close() }
        let card = try source.select(in: model)
        let shown = try await model.generateTestPreview(cardID: card)
        let ready = model.previewControls(cardID: card)
        let action = try #require(ready.sharing)
        let probe = YearInReviewShareProbe()
        probe.tap(model, cardID: card)
        let sheet = try await probe.mounted()
        let grant = try #require(source.permission)
        grant.revoke()
        #expect(sheet.item.read() == nil && model.cardPreview.result == nil)
        #expect(action.ticket.current(in: action.session) == nil)
        try await dataSafetyEventually("Die alte Präsentation muss schließen.") { sheet.dismissCount == 1 }
        sheet.events.didDismiss()
        source.permission = YearInReviewCoverGrant(filmID: grant.filmID, posterPath: grant.posterPath)
        ready.generate()
        model.requestPreview(cardID: card)
        #expect(model.previewTask == nil && model.previewControls(cardID: card).sharing == nil)
        guard case .failed(.coverUnavailable) = model.cardPreview else {
            Issue.record("Die Entziehung des Covers muss erklärt werden.")
            return
        }
        let repair = try #require(model.coverControl(cardID: card))
        #expect(repair.selected && !repair.available)
        repair.set(false)
        model.expectIdlePreview()
        let cinema = try await model.generateTestPreview(cardID: card)
        #expect(!cinema.hasCover && cinema.text == shown.text)
        #expect(source.reads.count == 1 && source.remote == 0)
    }

    @Test func replacementWithTheSameKeyCannotInheritApprovalOrTheRenderedImage() async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        let source = YearInReviewCoverProbe()
        let model = try await source.open(setup)
        defer { model.close() }
        let card = try source.select(in: model)
        let first = try await model.generateTestPreview(cardID: card)
        let controls = model.previewControls(cardID: card)
        let share = try #require(controls.sharing)
        let old = try #require(source.permission)
        source.permission = YearInReviewCoverGrant(filmID: old.filmID, posterPath: old.posterPath)
        #expect(share.ticket.current(in: share.session) == nil)
        source.permission = old
        #expect(model.cardPreview.result == nil && model.cardSession.cover.lost)
        #expect(share.ticket.current(in: share.session) == nil)
        controls.generate()
        #expect(model.previewTask == nil && source.reads.count == 1)
        model.coverControl(cardID: card)?.set(false)
        model.coverControl(cardID: card)?.set(true)
        let replacement = try await model.generateTestPreview(cardID: card)
        #expect(first !== replacement && replacement.hasCover && source.reads.count == 2)
        #expect(YearInReviewPreviewVersion.current.format == 1)
        #expect(YearInReviewPreviewVersion.current.layout == 2)
    }
}
#endif
