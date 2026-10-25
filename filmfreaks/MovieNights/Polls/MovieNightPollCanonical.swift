import Foundation

/// One JSON Date boundary for admission, receipts and transport. Converting a
/// Foundation Date to Unix seconds can change a fractional bit on its first
/// round trip. Baselines and retries compare the value that is actually stored.
nonisolated enum MovieNightPollCanonical {
    static func data<T: Encodable>(_ value: T) throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        encoder.dateEncodingStrategy = .custom { date, encoder in
            var container = encoder.singleValueContainer()
            try container.encode(date.timeIntervalSince1970)
        }
        return try encoder.encode(value)
    }

    static func decode<T: Decodable>(_ type: T.Type, from data: Data) throws -> T {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .custom { decoder in
            let container = try decoder.singleValueContainer()
            return Date(timeIntervalSince1970: try container.decode(Double.self))
        }
        return try decoder.decode(type, from: data)
    }

    static func value<T: Codable>(_ value: T) throws -> T {
        try decode(T.self, from: data(value))
    }
}

nonisolated extension MovieNightPollCommand {
    func canonicalized() throws -> Self { try MovieNightPollCanonical.value(self) }
}
