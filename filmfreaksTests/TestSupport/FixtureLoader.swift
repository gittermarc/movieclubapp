import Foundation

private final class FixtureBundleAnchor: NSObject {}

enum FixtureLoaderError: LocalizedError {
    case fixtureNotFound(String)

    var errorDescription: String? {
        switch self {
        case let .fixtureNotFound(name):
            return "Fixture not found in filmfreaksTests: \(name)"
        }
    }
}

enum FixtureLoader {
    static var availableFixtureNames: [String] {
        EmbeddedFixtureCatalog.contentsByName.keys.sorted()
    }

    static func fixtureURL(named name: String) throws -> URL {
        guard EmbeddedFixtureCatalog.contentsByName[name] != nil else {
            throw FixtureLoaderError.fixtureNotFound(name)
        }
        let bundle = Bundle(for: FixtureBundleAnchor.self)
        guard bundle.bundleURL.pathExtension == "xctest", let root = bundle.resourceURL else {
            throw FixtureLoaderError.fixtureNotFound(name)
        }

        // Folder references preserve directories. Synchronized Xcode groups can
        // instead copy the individual JSON files to the test bundle's root.
        let nested = root.appendingPathComponent("Fixtures", isDirectory: true)
            .appendingPathComponent(name)
        let grouped = root.appendingPathComponent(name)
        var candidates = [nested, grouped]
        let basename = grouped.lastPathComponent
        let matches = availableFixtureNames.filter { $0 == basename || $0.hasSuffix("/" + basename) }
        if matches.count == 1 {
            candidates.append(root.appendingPathComponent(basename))
        }
        guard let url = candidates.first(where: { FileManager.default.fileExists(atPath: $0.path) }) else {
            throw FixtureLoaderError.fixtureNotFound(name)
        }
        return url
    }

    static func data(named name: String) throws -> Data {
        guard let embedded = EmbeddedFixtureCatalog.contentsByName[name] else {
            throw FixtureLoaderError.fixtureNotFound(name)
        }
        // Only a missing resource uses the catalog. Read and decoding errors surface.
        if let url = try? fixtureURL(named: name) {
            return try Data(contentsOf: url)
        }
        return Data(embedded.utf8)
    }

    static func decode<T: Decodable>(
        _ type: T.Type,
        named name: String,
        using decoder: JSONDecoder = TestFixtureDecoders.defaultDecoder()
    ) throws -> T {
        try decoder.decode(T.self, from: data(named: name))
    }
}
