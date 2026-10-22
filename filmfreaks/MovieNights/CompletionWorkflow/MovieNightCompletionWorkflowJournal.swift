import Foundation

/// One process owner, small local workflow facts only. Transport remains entirely
/// in the existing Movie / MovieNight dirty journals and their coordinators.
@MainActor
final class MovieNightCompletionWorkflowJournal {
    private struct File: Codable {
        let schemaVersion: Int
        var intents: [String: MovieNightCompletionIntent]
    }
    let fileURL: URL
    private let files: any PersistenceFileAccess

    init(rootURL: URL, fileAccess: any PersistenceFileAccess = AtomicPersistenceFileAccess()) {
        fileURL = rootURL.appendingPathComponent("movie-night-completion-workflows.json")
        files = fileAccess
    }

    func entries() throws -> [String: MovieNightCompletionIntent] {
        guard let data = try files.readDataIfPresent(at: fileURL) else { return [:] }
        let file = try decoder().decode(File.self, from: data)
        guard file.schemaVersion == 1,
              Set(file.intents.values.map(\.id)).count == file.intents.count else {
            throw MovieNightCompletionWorkflowError.journalInvalid
        }
        for (key, intent) in file.intents {
            try intent.validate()
            guard key == intent.key else { throw MovieNightCompletionWorkflowError.journalInvalid }
        }
        return file.intents
    }

    /// Read / compare / atomic replace / exact read-back is one synchronous turn.
    /// A failed verification may already have written bytes: retry reads them.
    @discardableResult
    func put(_ value: MovieNightCompletionIntent, replacing expected: MovieNightCompletionIntent?) throws -> MovieNightCompletionIntent {
        try value.validate()
        var current = try entries()
        guard try canonical(current[value.key]) == canonical(expected) else { throw MovieNightCompletionWorkflowError.eventChanged }
        guard !current.values.contains(where: { $0.id == value.id && $0.key != value.key }) else {
            throw MovieNightCompletionWorkflowError.journalInvalid
        }
        current[value.key] = value
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .secondsSince1970
        encoder.outputFormatting = [.sortedKeys]
        let data = try encoder.encode(File(schemaVersion: 1, intents: current))
        try files.writeDataAtomically(data, to: fileURL)
        guard try files.readDataIfPresent(at: fileURL) == data else {
            throw MovieNightCompletionWorkflowError.verification
        }
        guard let stored = try decoder().decode(File.self, from: data).intents[value.key] else {
            throw MovieNightCompletionWorkflowError.verification
        }
        return stored
    }

    private func decoder() -> JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .secondsSince1970
        return decoder
    }

    private func canonical(_ intent: MovieNightCompletionIntent?) throws -> Data {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .secondsSince1970
        encoder.outputFormatting = [.sortedKeys]
        return try encoder.encode(intent)
    }
}
