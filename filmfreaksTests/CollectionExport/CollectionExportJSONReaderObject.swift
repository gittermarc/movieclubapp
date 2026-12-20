#if targetEnvironment(simulator)
import CoreFoundation
import Foundation

nonisolated enum CollectionExportJSONReaderError: Error {
    case invalidDocument
    case unexpectedKeys
    case wrongType(String)
}

/// JSONSerialization bridges both true and 1 to NSNumber. A Swift cast alone loses that distinction.
nonisolated struct CollectionExportJSONReaderObject {
    private let fields: [String: Any]

    init(_ raw: Any, keys: Set<String>) throws {
        guard let fields = raw as? [String: Any], Set(fields.keys) == keys else {
            throw CollectionExportJSONReaderError.unexpectedKeys
        }
        self.fields = fields
    }

    func value<T>(_ key: String, as type: T.Type) throws -> T {
        guard let item = fields[key] as? T else { throw CollectionExportJSONReaderError.wrongType(key) }
        return item
    }

    func nullable<T>(_ key: String, as type: T.Type) throws -> T? {
        if fields[key] is NSNull { return nil }
        return try value(key, as: type)
    }

    func flag(_ key: String) throws -> Bool {
        let number = try value(key, as: NSNumber.self)
        guard CFGetTypeID(number) == CFBooleanGetTypeID() else {
            throw CollectionExportJSONReaderError.wrongType(key)
        }
        return number.boolValue
    }

    func integer(_ key: String) throws -> Int? {
        guard let number = try nullable(key, as: NSNumber.self) else { return nil }
        guard CFGetTypeID(number) == CFNumberGetTypeID(), let result = Int(number.stringValue) else {
            throw CollectionExportJSONReaderError.wrongType(key)
        }
        return result
    }

    func date(_ key: String, dayOnly: Bool = false) throws -> String? {
        guard let text = try nullable(key, as: String.self) else { return nil }
        let pattern = dayOnly ? "0000-00-00" : "0000-00-00T00:00:00.000Z"
        let valid = zip(text.utf8, pattern.utf8).allSatisfy { byte, token in
            token == 48 ? (byte >= 48 && byte <= 57) : byte == token
        }
        guard text.utf8.count == pattern.utf8.count, valid else {
            throw CollectionExportJSONReaderError.wrongType(key)
        }
        return text
    }
}
#endif
