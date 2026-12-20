#if DEBUG && targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct YearInReviewPreviewRaceTests {
    @Test func staleControlActionsCannotStartOrDismissANewerPreviewInTheSameEditor() async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        let model = setup.owner()
        defer { model.close() }
        model.start()
        _ = try await model.finishedSnapshot()
        let token = try model.openDefaultHistoryCard(.club)
        let previous = model.previewControls(cardID: token)
        model.setCardOption(.title, enabled: true, cardID: token)
        model.setCardOption(.title, enabled: false, cardID: token)
        previous.generate()
        model.expectIdlePreview()
        model.previewControls(cardID: token).generate()
        let task = try #require(model.previewTask)
        let cancel = model.previewControls(cardID: token)
        await task.value
        let ready = try #require(model.cardPreview.result)
        cancel.discard()
        let controls = model.previewControls(cardID: token)
        #expect(controls.state.result === ready)
        let foreign = model.previewControls(cardID: YearInReviewHistory.id(242))
        #expect(foreign.state.result == nil)
        controls.discard()
        model.expectIdlePreview()
        let newer = try await model.generateTestPreview(cardID: token)
        controls.discard()
        #expect(model.cardPreview.result === newer)
    }

    @Test func returningToTheSameChoicesCannotRestoreAnOldImageOrReplaceItsSuccessor() async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        let model = setup.owner()
        defer { model.close() }
        model.start()
        _ = try await model.finishedSnapshot()
        let token = try model.chooseHistoryCardExtras(.club)
        let editor = try #require(model.cardEditor)
        let probe = YearInReviewPreviewProbe()
        defer { probe.gate.release() }
        let first = try await probe.holdFirst(in: model, cardID: token)
        model.setCardOption(.title, enabled: false, cardID: token)
        #expect(first.isCancelled)
        model.setCardOption(.title, enabled: true, cardID: token)
        #expect(model.cardEditor == editor)
        model.expectIdlePreview()
        let fresh = try await model.generateTestPreview(cardID: token)
        #expect(probe.inputs == [editor.content, editor.content])
        probe.gate.release()
        await first.value
        #expect(probe.gate.hasFinished)
        #expect(model.cardPreview.result === fresh)
        model.setCardOption(.average, enabled: false, cardID: token)
        model.setCardOption(.average, enabled: true, cardID: token)
        #expect(model.cardEditor == editor)
        model.expectIdlePreview()
    }

    @Test func explicitCancellationPreservesPermissionButALateFailureCannotHideTheRetry() async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        let model = setup.owner()
        defer { model.close() }
        model.start()
        _ = try await model.finishedSnapshot()
        let token = try model.chooseHistoryCardExtras(.club)
        let editor = try #require(model.cardEditor)
        let probe = YearInReviewPreviewProbe(.tooLong)
        defer { probe.gate.release() }
        let first = try await probe.holdFirst(in: model, cardID: token)
        model.discardPreview(cardID: token)
        #expect(first.isCancelled)
        model.expectIdlePreview()
        #expect(model.cardEditor == editor)
        let retry = try await model.generateTestPreview(cardID: token)
        probe.gate.release()
        await first.value
        #expect(probe.gate.hasFinished)
        #expect(model.cardPreview.result === retry)
        model.discardPreview(cardID: token)
        model.expectIdlePreview()
        #expect(model.cardEditor == editor)
        #expect(probe.inputs.count == 2)
    }

    @Test func eachFormattingAndLayoutRevisionRetiresInFlightAndReadyImagesEvenAfterReturning() async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        let model = setup.owner()
        defer { model.close() }
        model.start()
        _ = try await model.finishedSnapshot()
        let token = try model.chooseHistoryCardExtras(.club)
        let editor = try #require(model.cardEditor)
        let version = YearInReviewPreviewVersion.current
        let changes = [
            YearInReviewPreviewVersion(format: version.format + 1, layout: version.layout),
            YearInReviewPreviewVersion(format: version.format, layout: version.layout + 1)
        ]
        for changed in changes {
            let probe = YearInReviewPreviewProbe()
            defer { probe.gate.release() }
            let first = try await probe.holdFirst(in: model, cardID: token)
            model.configurePreview(probe.renderer, version: changed)
            #expect(first.isCancelled)
            model.configurePreview(probe.renderer, version: version)
            probe.gate.release()
            await first.value
            model.expectIdlePreview()
            _ = try await model.generateTestPreview(cardID: token)
            model.configurePreview(probe.renderer, version: changed)
            model.configurePreview(probe.renderer, version: version)
            model.expectIdlePreview()
            #expect(model.cardEditor == editor)
            #expect(probe.versions == [version, version])
        }
    }
}
#endif
