#if DEBUG
import Foundation

/// A confirmed empty collection is data. Only a new session may seed it.
@MainActor
enum AppShellUITestSessionSeed {
    private struct Marker: Codable, Equatable {
        let version: Int
        let name: String
        let completed: Bool
    }

    static func isPrepared(_ name: String, root: URL) throws -> Bool {
        let url = markerURL(name, root: root)
        guard FileManager.default.fileExists(atPath: url.path) else { return false }
        let marker = try JSONDecoder().decode(Marker.self, from: Data(contentsOf: url))
        guard marker.version == 1, marker.name == name, marker.completed else {
            throw CocoaError(.fileReadCorruptFile)
        }
        return true
    }

    static func begin(_ name: String, root: URL) throws {
        try write(Marker(version: 1, name: name, completed: false), root: root)
    }

    static func complete(_ name: String, root: URL) throws {
        try write(Marker(version: 1, name: name, completed: true), root: root)
    }

    private static func markerURL(_ name: String, root: URL) -> URL {
        root.appendingPathComponent("fixtureSeeds", isDirectory: true)
            .appendingPathComponent(name + ".json")
    }

    private static func write(_ marker: Marker, root: URL) throws {
        let url = markerURL(marker.name, root: root)
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        let bytes = try JSONEncoder().encode(marker)
        try bytes.write(to: url, options: .atomic)
        guard try Data(contentsOf: url) == bytes else { throw CocoaError(.fileWriteUnknown) }
    }
}
#endif
