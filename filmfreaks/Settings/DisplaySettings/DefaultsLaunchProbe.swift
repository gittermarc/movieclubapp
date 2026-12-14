import Foundation
import os

/// Compare only the previous process's receipt. A read immediately after
/// defaults.set may simply return the process's in-memory copy.
@MainActor
enum DefaultsLaunchProbe {
    nonisolated enum Status: String, Equatable {
        case firstLaunch, confirmed, mismatch, fileError, sameProcess
    }

    private nonisolated struct Marker: Codable {
        let version: Int
        let processID: String
        let token: UUID
    }

    static let key = "ff.defaultsLaunchProbe.v1"
    static let fileName = "defaults-launch-probe-v1.json"
    private static let log = Logger(subsystem: "filmfreaks", category: "DefaultsLaunchProbe")

    static func check(root: URL, defaults: UserDefaults, domain: String, processID: String) -> Status {
        let status: Status
        do {
            status = try compareAndRotate(root: root, defaults: defaults, domain: domain, processID: processID)
        } catch {
            status = .fileError
        }
        log.notice("DefaultsLaunchProbe \(status.rawValue, privacy: .public)")
        return status
    }

    private static func compareAndRotate(
        root: URL, defaults: UserDefaults, domain: String, processID: String
    ) throws -> Status {
        guard root.isFileURL, !domain.isEmpty, !processID.isEmpty else { return .fileError }
        let url = root.appendingPathComponent(fileName)
        let previous = try read(url)
        guard previous?.processID != processID else { return .sameProcess }

        let result: Status
        if let previous {
            let stored = defaults.persistentDomain(forName: domain)?[key] as? String
            result = stored == previous.token.uuidString ? .confirmed : .mismatch
        } else {
            result = .firstLaunch
        }

        // Rotation after a mismatch allows a later process to detect recovery.
        // Never replace a damaged, inaccessible or newer receipt with a new one.
        let next = Marker(version: 1, processID: processID, token: UUID())
        let bytes = try JSONEncoder().encode(next)
        let disk = AtomicPersistenceFileAccess()
        try disk.writeDataAtomically(bytes, to: url)
        guard try disk.readDataIfPresent(at: url) == bytes else { return .fileError }
        defaults.set(next.token.uuidString, forKey: key)
        return result
    }

    private static func read(_ url: URL) throws -> Marker? {
        let attributes: [FileAttributeKey: Any]
        do {
            attributes = try FileManager.default.attributesOfItem(atPath: url.path)
        } catch let error as CocoaError where error.code == .fileNoSuchFile || error.code == .fileReadNoSuchFile {
            return nil
        }
        guard attributes[.type] as? FileAttributeType == .typeRegular else {
            throw CocoaError(.fileReadCorruptFile)
        }
        let marker = try JSONDecoder().decode(Marker.self, from: Data(contentsOf: url))
        guard marker.version == 1, !marker.processID.isEmpty else { throw CocoaError(.fileReadCorruptFile) }
        return marker
    }
}
