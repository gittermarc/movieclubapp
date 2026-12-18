import Testing
@testable import filmfreaks

extension ContentMovieItemsModelTests {
    @Test func inactiveClubOrderDoesNotRebuildForRankingOnlyFacts() async throws {
        let model = ContentMovieItemsModel(searchIndex: backlogIndex())
        let ordinary = backlogInputs(enabled: false)
        model.update(ordinary)
        try await waitForUpdate(model)
        var films = backlogExamples
        films[1].genreIds = [18]
        let changed = backlogInputs(backlog: films, enabled: false)
        let rebuilt = model.update(changed)
        #expect(!rebuilt)
        #expect(!model.isBuilding && !model.backlogHasEvidence)
        #expect(model.backlogItems(for: changed).allSatisfy { $0.clubMatch == nil })

        let enabled = backlogInputs(backlog: films)
        let requested = model.update(enabled)
        #expect(requested)
        try await waitForUpdate(model)
        let ranked = backlogInputs()
        let reweighted = model.update(ranked)
        #expect(reweighted)
        try await waitForUpdate(model)
        #expect(model.backlogItems(for: ranked).first?.id == Club.id(22))
    }
}
