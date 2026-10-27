import Foundation

extension PersonPopularityStore {
    /// Value provenance is distinct from the most recent failed attempt.
    nonisolated struct PopularityRecord: Codable, Equatable, Sendable {
        let lastKnownPopularity: Double?
        let observedAt: Date?
        let lastFailureAt: Date?

        var popularity: Double { lastKnownPopularity ?? 0 }
        var isFailure: Bool { lastFailureAt != nil }
        var lastUpdated: Date { observedAt ?? lastFailureAt ?? .distantPast }

        init(lastKnownPopularity: Double?, observedAt: Date?, lastFailureAt: Date?) {
            self.lastKnownPopularity = lastKnownPopularity
            self.observedAt = observedAt
            self.lastFailureAt = lastFailureAt
        }

        private enum CodingKeys: String, CodingKey {
            case schemaVersion, lastKnownPopularity, observedAt, lastFailureAt
            case popularity, lastUpdated, isFailure
        }

        init(from decoder: Decoder) throws {
            let values = try decoder.container(keyedBy: CodingKeys.self)
            if try values.decodeIfPresent(Int.self, forKey: .schemaVersion) != nil {
                let value = try values.decodeIfPresent(Double.self, forKey: .lastKnownPopularity)
                lastKnownPopularity = value.flatMap { $0.isFinite && $0 >= 0 ? $0 : nil }
                let observation = try values.decodeIfPresent(Date.self, forKey: .observedAt)
                observedAt = lastKnownPopularity == nil ? nil : observation.flatMap(Self.validDate)
                lastFailureAt = try values.decodeIfPresent(Date.self, forKey: .lastFailureAt).flatMap(Self.validDate)
            } else {
                let value = try values.decode(Double.self, forKey: .popularity)
                let date = try values.decode(Date.self, forKey: .lastUpdated)
                let failed = try values.decodeIfPresent(Bool.self, forKey: .isFailure) ?? false
                let valid = value.isFinite && value >= 0
                // Legacy failure zero is ambiguous: it was also the missing placeholder.
                lastKnownPopularity = valid && (!failed || value > 0) ? value : nil
                observedAt = valid && !failed ? Self.validDate(date) : nil
                lastFailureAt = failed ? Self.validDate(date) : nil
            }
        }

        func encode(to encoder: Encoder) throws {
            var values = encoder.container(keyedBy: CodingKeys.self)
            try values.encode(2, forKey: .schemaVersion)
            try values.encodeIfPresent(lastKnownPopularity, forKey: .lastKnownPopularity)
            try values.encodeIfPresent(observedAt, forKey: .observedAt)
            try values.encodeIfPresent(lastFailureAt, forKey: .lastFailureAt)
        }

        private static func validDate(_ date: Date) -> Date? {
            date.timeIntervalSinceReferenceDate.isFinite ? date : nil
        }
    }

    nonisolated private struct PersistedEntry: Codable {
        let personId: Int
        let record: PopularityRecord
    }

    func loadFromDisk() {
        guard let data = defaults.data(forKey: Self.storageKey),
              let entries = try? JSONDecoder().decode([PersistedEntry].self, from: data) else { return }
        var loaded: [Int: PopularityRecord] = [:]
        for entry in entries where entry.personId > 0 {
            guard entry.record.lastKnownPopularity != nil || entry.record.lastFailureAt != nil else { continue }
            loaded[entry.personId] = entry.record
        }
        recordsFromDisk(loaded)
    }

    func saveToDisk() {
        let entries = records.keys.sorted().compactMap { id in
            records[id].map { PersistedEntry(personId: id, record: $0) }
        }
        guard let data = try? JSONEncoder().encode(entries) else { return }
        defaults.set(data, forKey: Self.storageKey)
        didPersist()
    }
}
