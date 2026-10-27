import Foundation
import Testing
@testable import filmfreaks

private nonisolated struct LegacyPopularityRecord: Codable {
    let popularity: Double
    let lastUpdated: Date
    let isFailure: Bool?
}

private nonisolated struct LegacyPopularityEntry: Codable {
    let personId: Int
    let record: LegacyPopularityRecord
}

@MainActor
struct PersonPopularityLegacyTests {
    @Test func oldSuccessAndFailureRecordsKeepTheirDistinctProvenanceUnderTheSameKey() async throws {
        let suite = try TestUserDefaultsSuite(prefix: "person.legacy")
        let clock = PersonPopularityTestClock()
        let observed = clock.date.addingTimeInterval(-100)
        let entries = [
            LegacyPopularityEntry(personId: 1, record: .init(popularity: 7, lastUpdated: observed, isFailure: nil)),
            LegacyPopularityEntry(personId: 2, record: .init(popularity: 12, lastUpdated: observed, isFailure: true)),
            LegacyPopularityEntry(personId: 3, record: .init(popularity: 0, lastUpdated: observed, isFailure: true)),
            LegacyPopularityEntry(personId: 4, record: .init(popularity: 0, lastUpdated: observed, isFailure: false)),
            LegacyPopularityEntry(personId: 0, record: .init(popularity: 8, lastUpdated: observed, isFailure: false)),
            LegacyPopularityEntry(personId: 5, record: .init(popularity: -1, lastUpdated: observed, isFailure: false))
        ]
        suite.defaults.set(try JSONEncoder().encode(entries), forKey: PersonPopularityTestSupport.key)
        let source = PersonPopularityTestTransport()
        let store = PersonPopularityTestSupport.store(suite, clock: clock, transport: source)
        #expect(store.records[1]?.observedAt == observed)
        #expect(store.isFreshSuccess(for: 1))
        #expect(store.records[2]?.observedAt == nil)
        #expect(store.records[2]?.lastFailureAt == observed)
        #expect(store.popularitySnapshot()[2] == 12)
        #expect(!store.isFreshSuccess(for: 2))
        #expect(store.records[3]?.observedAt == nil)
        #expect(store.popularitySnapshot()[3] == nil)
        #expect(store.popularitySnapshot()[4] == 0)
        #expect(store.isFreshSuccess(for: 4))
        #expect(store.records[0] == nil)
        #expect(store.popularitySnapshot()[5] == nil)
        await store.preloadPopularity(for: [1, 2, 3, 4])
        #expect(await source.calls.isEmpty)
        store.seed(personId: 6, popularity: 2, observedAt: clock.date)
        let reloaded = PersonPopularityTestSupport.store(suite, clock: clock, transport: source)
        #expect(reloaded.records[2]?.observedAt == nil)
        #expect(reloaded.records[2]?.lastFailureAt == observed)
        #expect(reloaded.popularitySnapshot()[2] == 12)
        #expect(reloaded.popularitySnapshot()[3] == nil)
        #expect(reloaded.records[6]?.observedAt == clock.date)
    }
}
