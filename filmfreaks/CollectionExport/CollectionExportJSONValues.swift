import Foundation

/// JSON scalars only. All unescaped UTF-8 bytes pass through verbatim.
/// A control character can cost six bytes, all charged to the same budget.
nonisolated extension CollectionExportBytes {
    mutating func jsonText(_ value: String?) throws {
        guard let value else { return try writeASCII("null") }
        try write(34)
        for byte in value.utf8 {
            switch byte {
            case 34, 92:
                try write(92)
                try write(byte)
            case 8: try writeASCII("\\b")
            case 9: try writeASCII("\\t")
            case 10: try writeASCII("\\n")
            case 12: try writeASCII("\\f")
            case 13: try writeASCII("\\r")
            case 0..<32:
                try writeASCII("\\u00")
                try write(Self.hexDigit(byte >> 4))
                try write(Self.hexDigit(byte & 15))
            default:
                try write(byte)
            }
        }
        try write(34)
    }

    private static func hexDigit(_ value: UInt8) -> UInt8 {
        value < 10 ? 48 + value : 87 + value
    }

    mutating func jsonStrings(_ values: [String]?) throws {
        guard let values else { return try writeASCII("null") }
        try writeASCII("[")
        for (index, value) in values.enumerated() {
            if index != 0 { try writeASCII(",") }
            try jsonText(value)
        }
        try writeASCII("]")
    }

    mutating func jsonNumber(_ value: Int?) throws {
        guard let value else { return try writeASCII("null") }
        try writeASCII(String(value))
    }

    mutating func jsonBoolean(_ value: Bool) throws {
        try writeASCII(value ? "true" : "false")
    }

    /// The projector owns calendar semantics. Check the wire shape without
    /// reparsing dates, changing the local day or using the device's locale.
    mutating func jsonDate(_ value: String?, dayOnly: Bool = false) throws {
        guard let value else { return try writeASCII("null") }
        var input = value.utf8.makeIterator()
        let pattern = dayOnly ? "0000-00-00" : "0000-00-00T00:00:00.000Z"
        for expected in pattern.utf8 {
            guard let byte = input.next(),
                  expected == 48 ? (byte >= 48 && byte <= 57) : byte == expected else {
                throw CollectionExportFileError.encodingFailed
            }
        }
        guard input.next() == nil else { throw CollectionExportFileError.encodingFailed }
        try jsonText(value)
    }
}
