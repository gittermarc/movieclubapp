import Foundation
import Combine

/// Process-owned local person facts. Only explicitly requested IDs are loaded.
@MainActor
final class PersonPopularityStore: ObservableObject {
    static let shared = PersonPopularityStore(defaults: DataSafetyRuntime.defaults,
        fetch: { id in
            guard let value = try await TMDbAPI.shared.fetchPersonDetails(id: id).popularity else {
                throw MissingPopularity.value
            }
            return value
        })

    nonisolated private enum MissingPopularity: Error { case value }

    nonisolated struct Seed: Hashable, Sendable {
        let personId: Int
        let popularity: Double
    }

    static let storageKey = "FilmFreaks.personPopularity.v1"
    static let successTTL: TimeInterval = 30 * 24 * 60 * 60
    static let failureTTL: TimeInterval = 6 * 60 * 60

    @Published private(set) var records: [Int: PopularityRecord] = [:]

    let defaults: UserDefaults
    let now: @MainActor () -> Date
    let fetch: @Sendable (Int) async throws -> Double
    let didPersist: @MainActor () -> Void
    var versions: [Int: UUID] = [:]
    var consumers: [UUID: Consumer] = [:]
    var flights: [Int: Flight] = [:]
    var pending: [Int] = []
    var pendingIndex = 0
    var runningCount = 0

    init(defaults: UserDefaults,
         now: @escaping @MainActor () -> Date = { Date() },
         fetch: @escaping @Sendable (Int) async throws -> Double,
         didPersist: @escaping @MainActor () -> Void = {}) {
        self.defaults = defaults
        self.now = now
        self.fetch = fetch
        self.didPersist = didPersist
        loadFromDisk()
    }

    /// A missing source date can supplement a missing last-known value only.
    func seed(personId: Int, popularity: Double, observedAt: Date? = nil) {
        ingestPopularity(seeds: [Seed(personId: personId, popularity: popularity)], observedAt: observedAt)
    }

    func ingestPopularity(fromCredits cast: [TMDbCast], crew: [TMDbCrew]?, observedAt: Date? = nil) {
        let castSeeds = cast.compactMap { person in
            person.popularity.map { Seed(personId: person.id, popularity: $0) }
        }
        let crewSeeds = (crew ?? []).compactMap { person in
            person.popularity.map { Seed(personId: person.id, popularity: $0) }
        }
        ingestPopularity(seeds: castSeeds + crewSeeds, observedAt: observedAt)
    }

    /// Validate and merge the entire batch before publishing or persisting once.
    func ingestPopularity(seeds: [Seed], observedAt: Date? = nil) {
        guard observedAt?.timeIntervalSinceReferenceDate.isFinite != false else { return }
        var updated = records
        var changed: Set<Int> = []
        for seed in seeds where seed.personId > 0 && Self.isValid(seed.popularity) {
            let previous = updated[seed.personId]
            if let observedAt {
                // Equal dates are the same observation, including repeated cache reads.
                guard previous?.observedAt.map({ observedAt > $0 }) ?? true else { continue }
                let failure = previous?.lastFailureAt.flatMap { $0 > observedAt ? $0 : nil }
                updated[seed.personId] = PopularityRecord(lastKnownPopularity: seed.popularity,
                    observedAt: observedAt, lastFailureAt: failure)
            } else {
                guard previous?.lastKnownPopularity == nil else { continue }
                updated[seed.personId] = PopularityRecord(lastKnownPopularity: seed.popularity,
                    observedAt: nil, lastFailureAt: previous?.lastFailureAt)
            }
            changed.insert(seed.personId)
        }
        guard !changed.isEmpty else { return }
        // Unknown-age supplements do not outrank a real observation in flight.
        if observedAt != nil {
            for id in changed { versions[id] = UUID() }
        }
        records = updated
        saveToDisk()
    }

    /// Last-known includes stale facts; freshness is assessed separately.
    func popularitySnapshot() -> [Int: Double] {
        records.compactMapValues(\.lastKnownPopularity)
    }

    func popularityValue(for personId: Int) -> Double {
        records[personId]?.lastKnownPopularity ?? 0
    }

    func isFreshSuccess(for personId: Int) -> Bool {
        guard let record = records[personId], record.lastKnownPopularity != nil,
              let observation = record.observedAt, !record.isFailure else { return false }
        return now().timeIntervalSince(observation) < Self.successTTL
    }

    func needsRequest(for personId: Int) -> Bool {
        guard personId > 0, !isFreshSuccess(for: personId) else { return false }
        if let failure = records[personId]?.lastFailureAt,
           now().timeIntervalSince(failure) < Self.failureTTL { return false }
        return true
    }

    static func isValid(_ value: Double) -> Bool { value.isFinite && value >= 0 }

    func publish(_ record: PopularityRecord, for personId: Int) {
        var updated = records
        updated[personId] = record
        versions[personId] = UUID()
        records = updated
        saveToDisk()
    }

    func recordsFromDisk(_ loaded: [Int: PopularityRecord]) {
        records = loaded
    }
}
