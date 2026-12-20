#if targetEnvironment(simulator)
import Foundation

/// JSONSerialization can consume U+FEFF at the start of an individual string
/// (swift-foundation issue 300). Keep it inside the string while Foundation
/// parses the structure, escapes, numbers, booleans and nulls.
nonisolated enum CollectionExportJSONTestParser {
    private static let prefix: UInt8 = 120 // ASCII x, including before keys and empty strings
    private typealias Failure = CollectionExportJSONReaderError

    static func read(_ bytes: Data, compact: Bool = false) throws -> Any {
        let protect = bytes.range(of: Data([0xEF, 0xBB, 0xBF])) != nil
            || bytes.range(of: Data("\\u".utf8)) != nil
        if !protect && !compact { return try JSONSerialization.jsonObject(with: bytes) }

        var buffer = Data()
        if protect { buffer.reserveCapacity(bytes.count) }
        var quoted = false
        var escaped = false
        for byte in bytes {
            if protect { buffer.append(byte) }
            if escaped {
                escaped = false
            } else if quoted && byte == 92 {
                escaped = true
            } else if byte == 34 {
                quoted.toggle()
                if quoted && protect { buffer.append(prefix) }
            } else if compact && !quoted && byte <= 32 {
                throw Failure.invalidDocument
            }
        }
        guard !quoted && !escaped else { throw Failure.invalidDocument }
        let value = try JSONSerialization.jsonObject(with: protect ? buffer : bytes)
        return protect ? try restore(value) : value
    }

    private static func restore(_ value: Any) throws -> Any {
        if let text = value as? String { return try unprefixed(text) }
        if let items = value as? [Any] { return try items.map(restore) }
        if let fields = value as? [String: Any] {
            var result: [String: Any] = [:]
            for (key, item) in fields {
                let name = try unprefixed(key)
                guard result[name] == nil else { throw Failure.invalidDocument }
                result[name] = try restore(item)
            }
            return result
        }
        return value
    }

    private static func unprefixed(_ text: String) throws -> String {
        guard text.utf8.first == prefix else { throw Failure.invalidDocument }
        // A combining mark can form one Character with the prefix.
        return String(decoding: text.utf8.dropFirst(), as: UTF8.self)
    }
}
#endif
