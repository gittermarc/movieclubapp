#if DEBUG && targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

extension YearInReviewPreviewRaceTests {
    @Test(arguments: [false, true])
    func repeatedGeometryCannotRestoreAnOldReplyOrItsButtons(lateFailure: Bool) async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        let source = YearInReviewCoverProbe()
        let model = try await source.open(setup)
        defer { model.close() }
        let card = try source.select(in: model)
        let editor = try #require(model.cardEditor)
        let probe = YearInReviewPreviewProbe(lateFailure ? .tooLong : .png)
        defer { probe.gate.release() }
        let task = try await probe.holdFirst(in: model, cardID: card)
        let old = model.previewControls(cardID: card)
        #expect(old.geometry == .card)
        old.setGeometry(.card)
        #expect(model.previewTask == task && !task.isCancelled)
        old.setGeometry(.story)
        #expect(task.isCancelled && model.cardGeometry == .story)
        model.expectIdlePreview()
        let story = model.previewControls(cardID: card)
        #expect(story.cover?.selected == true)
        story.setGeometry(.card)
        old.setGeometry(.story)
        old.cover?.set(false)
        old.generate()
        story.generate()
        model.expectIdlePreview()
        #expect(model.cardGeometry == .card && model.cardEditor == editor)
        #expect(source.reads.count == 1 && probe.geometries == [.card])
        let successor = try await model.generateTestPreview(cardID: card)
        #expect(successor.hasCover && successor.geometry == .card)
        probe.gate.release()
        await task.value
        old.discard()
        #expect(probe.gate.hasFinished && probe.geometries == [.card, .card])
        #expect(model.cardPreview.result === successor)
        #expect(source.reads.count == 2 && source.remote == 0)
    }

    @Test func switchingWhileReadingAnApprovedPosterCancelsOnlyTheOldPixels() async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        let source = YearInReviewCoverProbe()
        source.delayed = true
        defer { source.gate.release() }
        let model = try await source.open(setup)
        defer { model.close() }
        let card = try source.select(in: model)
        let render = YearInReviewPreviewProbe()
        render.gate.release()
        model.configurePreview(render.renderer)
        model.requestPreview(cardID: card)
        let job = try #require(model.previewTask)
        try await dataSafetyEventually("Die alte Plakatanfrage wartet auf ihre Antwort.") { source.gate.isHolding }
        let readers = model.imageWorkersForTesting
        try #require(readers.count == 1)
        model.setCardGeometry(.story, cardID: card)
        #expect(job.isCancelled && readers.allSatisfy { $0.isCancelled })
        source.gate.release()
        for reader in readers { await reader.value }
        await job.value
        model.expectIdlePreview()
        #expect(render.inputs.isEmpty && source.reads.count == 1)
        #expect(model.coverControl(cardID: card)?.selected == true)
        source.delayed = false
        let image = try await model.generateTestPreview(cardID: card)
        #expect(image.hasCover && image.geometry == .story)
        #expect(render.geometries == [.story] && source.reads.count == 2 && source.remote == 0)
    }

    @Test func explicitStoryChoiceSurvivesCorrectionButNeverANewCard() async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        let model = setup.owner()
        defer { model.close() }
        model.start()
        _ = try await model.finishedSnapshot()
        let card = try model.chooseHistoryCardExtras(.club)
        let editor = try #require(model.cardEditor)
        let probe = YearInReviewPreviewProbe()
        probe.gate.release()
        model.configurePreview(probe.renderer)
        let initial = model.previewControls(cardID: card)
        #expect(initial.geometry == .card)
        initial.setGeometry(.story)
        initial.generate()
        model.expectIdlePreview()
        #expect(probe.geometries.isEmpty)
        let controls = model.previewControls(cardID: card)
        controls.generate()
        controls.generate()
        let job = try #require(model.previewTask)
        await job.value
        let picture = try #require(model.cardPreview.result)
        let ready = model.previewControls(cardID: card)
        let share = try #require(ready.sharing)
        #expect(picture.geometry == .story && share.ticket.geometry == .story)
        #expect(share.ticket.current(in: share.session) === picture)
        #expect(picture.text == YearInReviewCardText.plainText(for: editor.content))
        ready.discard()
        model.expectIdlePreview()
        #expect(model.cardGeometry == .story && model.cardEditor == editor)
        #expect(share.ticket.current(in: share.session) == nil)
        model.closeCard(cardID: card)
        #expect(model.cardGeometry == nil)
        let next = try model.openDefaultHistoryCard(.club)
        #expect(next != card && model.cardGeometry == .card)
        controls.setGeometry(.story)
        model.setCardGeometry(.story, cardID: card)
        #expect(model.cardGeometry == .card && probe.geometries == [.story])
        model.expectIdlePreview()
    }
}
#endif
