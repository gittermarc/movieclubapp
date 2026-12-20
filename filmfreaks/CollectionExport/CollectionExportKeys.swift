import Foundation

/// One instance per projection. Allocate only when emitting a film, row or proven profile.
nonisolated struct CollectionExportKeys {
    private var profiles: [UUID: String] = [:]
    private(set) var ratingCount = 0

    mutating func nextRating() -> String {
        ratingCount += 1
        return Self.key("R", number: ratingCount)
    }

    mutating func profile(for owner: UUID?) -> String? {
        guard let owner else { return nil }
        if let key = profiles[owner] { return key }
        let key = Self.key("P", number: profiles.count + 1)
        profiles[owner] = key
        return key
    }

    static func film(number: Int) -> String { key("F", number: number) }

    private static func key(_ prefix: String, number: Int) -> String {
        let digits = String(number)
        return prefix + String(repeating: "0", count: max(0, 6 - digits.count)) + digits
    }
}
