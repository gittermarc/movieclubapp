import Foundation

/// JSONDecoder normally ignores unknown nested keys. At this boundary those
/// keys must keep the complete opaque payload mutation-protected instead.
nonisolated enum MovieNightPollPayloadShape {
    static let movieRefKeys: Set<String> = ["movieId", "title", "year", "posterPath", "tmdbId"]

    static func validate(_ object: [String: Any]) throws {
        if let options = object["options"] as? [[String: Any]] {
            switch object["kind"] as? String {
            case "date":
                for option in options { try requireKeys(option, allowed: ["id", "utcMinute"]) }
            case "film":
                for option in options {
                    try requireKeys(option, allowed: ["id", "movieRef"])
                    guard let ref = option["movieRef"] as? [String: Any] else {
                        throw MovieNightPollError.unreadable
                    }
                    try requireKeys(ref, allowed: movieRefKeys)
                }
            default: throw MovieNightPollError.unreadable
            }
        }
        if let ref = object["originalSuggestedMovie"] as? [String: Any] {
            try requireKeys(ref, allowed: movieRefKeys)
        }
        if let source = object["source"] as? [String: Any] {
            try requireKeys(source, allowed: ["presetID", "name"])
        }
    }

    private static func requireKeys(_ object: [String: Any], allowed: Set<String>) throws {
        guard Set(object.keys).isSubset(of: allowed) else { throw MovieNightPollError.unreadable }
    }
}
