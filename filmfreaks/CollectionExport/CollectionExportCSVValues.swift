import Foundation

nonisolated extension CollectionExportBytes {
    /// A missing field contributes no bytes between its two outer quotes.
    mutating func csvText(_ value: String?) throws {
        guard let value else { return }
        if try CollectionExportCSVText.requiresMarker(value, remaining: remainingByteCount) {
            try writeASCII(CollectionExportCSVText.marker)
        }
        for byte in value.utf8 {
            if byte == 34 { try write(34) }
            try write(byte)
        }
    }

    mutating func csvNumber(_ value: Int?) throws {
        if let value { try writeASCII(String(value)) }
    }

    mutating func csvBoolean(_ value: Bool) throws {
        try writeASCII(value ? "true" : "false")
    }

    mutating func csvDate(_ value: String?, dayOnly: Bool = false) throws {
        guard let value else { return }
        try CollectionExportV1.date(value, dayOnly: dayOnly)
        try writeASCII(value)
    }

    /// The cell starts with '['. Preserve each inner string as JSON, including
    /// empty names and formula prefixes. Double JSON quotes as the bytes arrive.
    mutating func csvNames(_ names: [String]?) throws {
        guard let names else { return }
        try write(91)
        for (index, name) in names.enumerated() {
            if index != 0 { try write(44) }
            _ = try CollectionExportCSVText.requiresMarker(name, remaining: remainingByteCount)
            try jsonText(name, doublingQuotes: true)
        }
        try write(93)
    }
}
