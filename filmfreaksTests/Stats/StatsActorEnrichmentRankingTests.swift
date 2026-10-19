import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct StatsActorEnrichmentRankingTests {
    typealias Fixture = StatsIncrementalTestSupport

    @Test func largeFrequencyTiesKeepEveryCandidateAndMatchThePreviousFinalRanking() async throws {
        let actors = (1...200).map { id in
            ActorEntry(personId: id, name: String(format: "Person %03d", id), count: id <= 5 ? 3 : (id <= 150 ? 2 : 1))
        }
        let source = StatsPopularityTestSource()
        defer { source.close() }
        let model = StatsViewModel(debounceNanos: 0, actorsPopularitySortLimit: 50,
            snapshotBuilder: { input in
                var base = Fixture.build(input)
                base.actorsByCountRaw = actors
                return base
            }, popularityClient: source.client)
        let inputs = Fixture.inputs(context: Fixture.context())
        model.update(inputs)
        try await dataSafetyEventually("The base must publish before the entire large tied cohort is released.") {
            model.phase(for: inputs) == .available && source.calls.count == 1
        }
        let task = try #require(model.updateTask)
        #expect(source.calls[0].ids == Array(1...150))
        #expect(model.actorsModel.value(for: inputs).actors.prefix(50).allSatisfy { $0.personId <= 50 })
        var values = Dictionary(uniqueKeysWithValues: (1...200).map { ($0, Double($0 % 13)) })
        values[150] = 99_999
        values[200] = 999_999 // A lower frequency may never outrank the cutoff cohort.
        source.finish(0, values: values)
        await task.value
        let expected = previousRanking(actors, popularity: values)
        let actual = model.actorsModel.value(for: inputs).actors
        #expect(actual == expected)
        #expect(actual[5].personId == 150)
        #expect(!actual.prefix(50).contains { $0.personId == 200 })
        #expect(model.snapshot(for: inputs).filteredMovies.count == 2)
        #expect(model.snapshot(for: inputs).overallAverageRating == 7)
    }

    @Test func equalNamesAndPopularityUseThePersonIDOnlyForOtherwiseUndefinedTies() {
        let actors = [ActorEntry(personId: 3, name: "Alex", count: 2),
                      ActorEntry(personId: 1, name: "alex", count: 2),
                      ActorEntry(personId: 2, name: "Alex", count: 2)]
        for order in [actors, Array(actors.reversed())] {
            let sorted = StatsSnapshotBuilder.sortActors(actors: order, popularityByPersonId: [:])
            #expect(sorted.map(\.personId) == [1, 2, 3])
        }
    }

    @Test func boundarySelectionRetainsSmallLimitsTiesAndLegacyIDs() {
        let actors = [ActorEntry(personId: -1, name: "Legacy", count: 5),
                      ActorEntry(personId: 1, name: "One", count: 3),
                      ActorEntry(personId: 2, name: "Two", count: 3),
                      ActorEntry(personId: 3, name: "Three", count: 1)]
        #expect(StatsActorPopularitySelection.personIDs(from: [], visibleLimit: 50).isEmpty)
        #expect(StatsActorPopularitySelection.personIDs(from: actors, visibleLimit: 0) == [-1])
        #expect(StatsActorPopularitySelection.personIDs(from: actors, visibleLimit: 2) == [-1, 1, 2])
        #expect(StatsActorPopularitySelection.personIDs(from: actors, visibleLimit: 50) == [-1, 1, 2, 3])
    }

    private func previousRanking(_ actors: [ActorEntry], popularity: [Int: Double]) -> [ActorEntry] {
        actors.sorted { first, second in
            if first.count != second.count { return first.count > second.count }
            let a = popularity[first.personId] ?? 0
            let b = popularity[second.personId] ?? 0
            if a != b { return a > b }
            return first.name.localizedCaseInsensitiveCompare(second.name) == .orderedAscending
        }
    }
}
