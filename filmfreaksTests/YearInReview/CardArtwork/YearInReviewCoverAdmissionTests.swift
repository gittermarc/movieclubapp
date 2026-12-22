#if DEBUG && targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct YearInReviewCoverAdmissionTests {
    private typealias Probe = YearInReviewCoverProbe
    private typealias Club = YearInReviewHistory

    @Test func noProofOrForeignProofLeavesTheTitleUsableWithoutAnyImageAccess() async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        let source = Probe()
        for denied in [true, false] {
            let model = try await source.open(setup, denied: denied)
            defer { model.close() }
            let card = try model.openDefaultHistoryCard(.club)
            #expect(source.resolved.isEmpty)
            #expect(model.previewControls(cardID: card).cover == nil)
            if !denied { source.permission = YearInReviewCoverGrant(filmID: Club.id(12), posterPath: "/wrong.png") }
            model.setCardOption(.title, enabled: true, cardID: card)
            let control = try #require(model.coverControl(cardID: card))
            #expect(!control.available && !control.selected)
            control.set(true)
            #expect(model.cardSession.cover.grant == nil)
            let preview = try await model.generateTestPreview(cardID: card)
            #expect(!preview.hasCover && preview.text.contains("Spitzenfilm · Flut"))
            #expect(model.previewControls(cardID: card).sharing != nil)
            #expect(source.reads.isEmpty && source.remote == 0)
            #expect(model.imageCatalogForTesting == nil)
        }
    }

    @Test func sameTitleDifferentWinnersUseOnlyTheApprovedFilmOfEachPerspective() async throws {
        let films = [
            Club.film(11, "Flut", Club.now, [Club.row(31, Club.a, 10), Club.row(32, Club.b, 2)]),
            Club.film(13, "Flut", Club.now, [Club.row(33, Club.a, 8), Club.row(34, Club.b, 10)])
        ]
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        let source = Probe()
        let model = try await source.open(setup, films: films)
        defer { model.close() }
        let club = try source.select(in: model)
        #expect(source.reads.isEmpty && source.resolved.allSatisfy { $0 == Club.id(13) })
        let first = try await model.generateTestPreview(cardID: club)
        #expect(first.hasCover && first.text.contains("Spitzenfilm · Flut"))
        #expect(source.reads.map(\.filmID) == [Club.id(13)])
        model.closeCard(cardID: club)
        _ = try await model.openPersonalYear()
        model.openCard(generation: model.generation)
        let mine = try #require(model.cardID)
        model.setCardOption(.title, enabled: true, cardID: mine)
        let wrong = try #require(model.coverControl(cardID: mine))
        #expect(!wrong.available && source.resolved.last == Club.id(11))
        source.permission = YearInReviewCoverGrant(filmID: Club.id(11), posterPath: ShellYearPoster.bridge.path)
        wrong.set(true)
        #expect(model.cardSession.cover.grant == nil)
        let correct = try #require(model.coverControl(cardID: mine))
        correct.set(true)
        let second = try await model.generateTestPreview(cardID: mine)
        #expect(second.hasCover && second.text.contains("Spitzenfilm · Flut"))
        #expect(source.reads.map(\.filmID) == [Club.id(13), Club.id(11)])
        #expect(source.reads.compactMap(\.posterPath) == [ShellYearPoster.tide.path, ShellYearPoster.bridge.path])
        #expect(source.remote == 0)
    }

    @Test func tiesAndMissingTitlesCannotExposeAWinnerOrACover() throws {
        for name in ["Flut", ""] {
            let films = [
                Club.film(11, "Flut", Club.now, [Club.row(31, Club.a, 8), Club.row(32, Club.b, 8)]),
                Club.film(13, name, Club.now, [Club.row(33, Club.a, name.isEmpty ? 9 : 8),
                                             Club.row(34, Club.b, name.isEmpty ? 9 : 8)])
            ]
            let fixture = try YearInReviewCardFixture(films)
            let own = try fixture.personal()
            for personal in [nil, own] as [YearInReviewPersonalSnapshot?] {
                let choice = YearInReviewCardProjector.selection(club: fixture.club, personal: personal)
                let value = try #require(choice)
                #expect(value.winnerID == nil && value.editor.titleCandidate == nil)
            }
        }
    }

    @Test func wrongArtworkAndMissingPixelsNeverFallThroughToAnotherPosterOrDownload() async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        let source = Probe()
        let model = try await source.open(setup)
        defer { model.close() }
        source.permission = YearInReviewCoverGrant(filmID: Club.id(13), posterPath: ShellYearPoster.harbor.path)
        let card = try source.select(in: model)
        try await source.expectCoverFailure(model, card: card)
        #expect(source.reads.isEmpty && model.previewTask == nil)
        model.closeCard(cardID: card)
        source.permission = YearInReviewCoverGrant(filmID: Club.id(13), posterPath: ShellYearPoster.tide.path)
        let again = try source.select(in: model)
        source.missing = true
        try await source.expectCoverFailure(model, card: again)
        #expect(source.reads.count == 1 && model.previewTask == nil)
        source.missing = false
        let image = try await model.generateTestPreview(cardID: again)
        #expect(image.hasCover && source.reads.count == 2 && source.remote == 0)
    }
}
#endif
