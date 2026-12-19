import Foundation

/// Anchor near ties to the true maximum. A new maximum may split an earlier
/// tie, so keep a count and a bounded prefix per distinct candidate value.
nonisolated struct YearInReviewPersonalPeak<Example: Equatable & Sendable> {
    private nonisolated struct Bucket {
        var count = 0
        var examples: [(id: UUID, example: Example)] = []

        mutating func append(_ example: Example, id: UUID) {
            count += 1
            examples.append((id, example))
            examples.sort { $0.id.uuidString < $1.id.uuidString }
            if examples.count > YearInReviewClubRules.exampleLimit { examples.removeLast() }
        }
    }

    private var maximum: Double?
    private var buckets: [Double: Bucket] = [:]

    mutating func record(_ example: Example, id: UUID, value: Double) {
        let tolerance = YearInReviewClubRules.tolerance
        if let current = maximum {
            if current - value > tolerance { return }
            if value - current > tolerance { buckets.removeAll(keepingCapacity: true) }
        }
        maximum = max(maximum ?? value, value)
        buckets[value, default: Bucket()].append(example, id: id)
    }

    func leaders() -> YearInReviewPersonalLeaders<Example> {
        var total = 0
        var result = Bucket()
        if let maximum {
            for (value, bucket) in buckets where maximum - value <= YearInReviewClubRules.tolerance {
                total += bucket.count
                for entry in bucket.examples { result.append(entry.example, id: entry.id) }
            }
        }
        return YearInReviewPersonalLeaders(count: total, examples: result.examples.map { $0.example })
    }
}
