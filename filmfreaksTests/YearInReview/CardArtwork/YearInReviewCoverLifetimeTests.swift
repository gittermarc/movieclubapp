#if DEBUG && targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct YearInReviewCoverLifetimeTests {
    private typealias Probe = YearInReviewCoverProbe

    @Test func removingTheTitleAlsoClosesTheVisualChoiceAfterAFormattingFailure() async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        var movies = YearInReviewHistory.watched
        movies[2].title = String(repeating: "W", count: 4097)
        let source = Probe()
        let model = try await source.open(setup, films: movies)
        defer { model.close() }
        let card = try source.select(in: model)
        model.requestPreview(cardID: card)
        let render = try #require(model.previewTask)
        await render.value
        guard case .failed(.titleTooLong) = model.cardPreview else {
            Issue.record("Der überlange Titel darf nicht gekürzt werden.")
            return
        }
        let old = model.previewControls(cardID: card)
        model.setCardOption(.title, enabled: false, cardID: card)
        #expect(model.cardSession.cover.grant == nil && model.coverControl(cardID: card) == nil)
        model.setCardOption(.title, enabled: true, cardID: card)
        #expect(model.coverControl(cardID: card)?.selected == false)
        old.generate()
        model.expectIdlePreview()
        model.setCardOption(.title, enabled: false, cardID: card)
        let corrected = try await model.generateTestPreview(cardID: card)
        #expect(!corrected.hasCover && !corrected.text.contains("Spitzenfilm"))
    }

    @Test(arguments: [false, true])
    func previousPixelsAndErrorsLoseToAnIdenticalNewSelection(lateError: Bool) async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        let source = Probe()
        let model = try await source.open(setup)
        defer { model.close() }
        let card = try source.select(in: model)
        let contents = try #require(model.cardEditor?.content)
        let delayed = YearInReviewPreviewProbe(lateError ? .tooLong : .png)
        defer { delayed.gate.release() }
        let task = try await delayed.holdFirst(in: model, cardID: card)
        let old = model.previewControls(cardID: card)
        let prior = try #require(old.cover)
        prior.set(false)
        #expect(task.isCancelled && model.cardEditor?.content == contents)
        let current = try #require(model.coverControl(cardID: card))
        current.set(true)
        prior.set(false)
        old.generate()
        model.expectIdlePreview()
        let image = try await model.generateTestPreview(cardID: card)
        delayed.gate.release()
        await task.value
        old.discard()
        #expect(image.hasCover && model.cardPreview.result === image)
        #expect(delayed.inputs == [contents, contents])
        #expect(source.reads.count == 2 && source.remote == 0)
    }

    @Test(arguments: ["title", "profile", "year", "read", "grant", "dismiss"])
    func cancelledPosterCannotStartRasterizationOrSupplyAnotherOpening(loss: String) async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        let source = Probe()
        source.delayed = true
        defer { source.gate.release() }
        let model = try await source.open(setup)
        defer { model.close() }
        _ = try await model.openPersonalYear()
        let card = try source.select(in: model)
        let render = YearInReviewPreviewProbe()
        render.gate.release()
        model.configurePreview(render.renderer)
        let controls = model.previewControls(cardID: card)
        controls.generate()
        controls.generate()
        let task = try #require(model.previewTask)
        try await dataSafetyEventually("Die lokalen Coverpixel werden zurückgehalten.") { source.gate.isHolding }
        let readers = model.imageWorkersForTesting
        try #require(readers.count == 1)
        switch loss {
        case "title":
            model.setCardOption(.title, enabled: false, cardID: card)
            model.setCardOption(.title, enabled: true, cardID: card)
            #expect(model.coverControl(cardID: card)?.selected == false)
        case "profile":
            setup.users.selectedUser = YearInReviewHistory.b
            setup.users.selectedUser = YearInReviewHistory.a
        case "year":
            model.select(year: 2025)
            model.select(year: 2026)
        case "read":
            let key = setup.movies.groupKey(setup.movies.currentGroupId)
            setup.movies.cacheLoadErrors[key] = "Unlesbar"
            setup.movies.cacheLoadErrors.removeValue(forKey: key)
        case "grant":
            source.permission?.revoke()
        default:
            model.closeCard(cardID: card)
        }
        #expect(task.isCancelled && readers.allSatisfy { $0.isCancelled })
        source.gate.release()
        for reader in readers { await reader.value }
        await task.value
        controls.generate()
        #expect(render.inputs.isEmpty && source.reads.count == 1 && source.remote == 0)
        #expect(model.previewTask == nil && model.cardPreview.result == nil)
        #expect(model.previewControls(cardID: card).sharing == nil)
    }
}
#endif
