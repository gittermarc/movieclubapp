import Foundation

/// A single app-owned writer across windows. Persist only explicit choices,
/// so missing defaults at launch never turn into stored factory settings.
@MainActor
final class DisplaySettingsArchive {
    nonisolated enum Value: Codable, Equatable {
        case text(String)
        case flag(Bool)

        func mirror(to defaults: UserDefaults, key: String) {
            switch self {
            case .text(let string): defaults.set(string, forKey: key)
            case .flag(let flag): defaults.set(flag, forKey: key)
            }
        }
    }

    private nonisolated struct Document: Codable {
        let version: Int
        var choices: [String: Value]
    }

    static let fileName = "display-settings-v1.json"
    private let url: URL
    private let disk: any PersistenceFileAccess
    private let allowsAccess: @MainActor () -> Bool
    private var saved: [String: Value] = [:]
    private var pending: [String: Value] = [:]
    private(set) var failed = false

    init(root: URL, disk: any PersistenceFileAccess = AtomicPersistenceFileAccess(),
         allowsAccess: @escaping @MainActor () -> Bool = { true }) {
        url = root.appendingPathComponent(Self.fileName)
        self.disk = disk
        self.allowsAccess = allowsAccess
        do {
            saved = try read()
        } catch {
            failed = true
        }
    }

    func value(for key: String) -> Value? {
        pending[key] ?? saved[key]
    }

    func stage(_ value: Value, for key: String) {
        pending[key] = value
    }

    /// Re-read before merging, including after an earlier read error. A broken
    /// or newer document never permits a replacement based on fallback values.
    func commit(mirroringTo defaults: UserDefaults) {
        guard failed || !pending.isEmpty else { return }
        do {
            var next = try read()
            let committed = pending
            if !committed.isEmpty {
                next.merge(committed) { _, edited in edited }
                let bytes = try JSONEncoder().encode(Document(version: 1, choices: next))
                try disk.writeDataAtomically(bytes, to: url)
                guard try disk.readDataIfPresent(at: url) == bytes else {
                    throw CocoaError(.fileReadCorruptFile)
                }
            }
            pending.removeAll()
            saved = next
            failed = false
            for (key, value) in committed {
                value.mirror(to: defaults, key: key)
            }
        } catch {
            failed = true
        }
    }

    private func read() throws -> [String: Value] {
        guard url.isFileURL, allowsAccess() else { throw CocoaError(.fileReadNoPermission) }
        guard let data = try disk.readDataIfPresent(at: url) else { return [:] }
        let document = try JSONDecoder().decode(Document.self, from: data)
        guard document.version == 1 else { throw CocoaError(.fileReadCorruptFile) }
        return document.choices
    }
}
