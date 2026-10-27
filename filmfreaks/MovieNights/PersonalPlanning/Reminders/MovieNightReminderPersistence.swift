import Foundation

nonisolated enum MovieNightReminderPersistenceError: Error, LocalizedError, Equatable, Sendable {
    case unreadable
    case verificationFailed
    case unavailable
    case invalidAdmission
    case operationConflict
    case generationExhausted

    var errorDescription: String? {
        switch self {
        case .unreadable: return "Die persönlichen Erinnerungswünsche sind nicht lesbar."
        case .verificationFailed: return "Die persönliche Erinnerungswahl konnte nicht dauerhaft bestätigt werden."
        case .unavailable: return "Die persönliche Erinnerungsablage ist in diesem Betriebsmodus nicht verfügbar."
        case .invalidAdmission: return "Die persönliche Auswahl ist nicht mehr aktuell. Öffne den Filmabend erneut."
        case .operationConflict: return "Dieser Erinnerungsauftrag gehört zu einer anderen Auswahl."
        case .generationExhausted: return "Die Erinnerung kann nicht erneut versioniert werden."
        }
    }
}

@MainActor
protocol MovieNightReminderPersistence: AnyObject {
    func load() throws -> Data?
    func save(_ data: Data) throws
}

/// Separate from the calendar receipt and every shared domain snapshot.
/// Construction and a missing read do not create a directory.
@MainActor
final class MovieNightReminderFilePersistence: MovieNightReminderPersistence {
    let fileURL: URL
    private let fileManager: FileManager
    private let allowsAccess: @MainActor () -> Bool

    init(rootURL: URL, fileName: String = "reminderPreferences-v1.json", fileManager: FileManager = .default,
         allowsAccess: @escaping @MainActor () -> Bool = { true }) {
        fileURL = rootURL.appendingPathComponent("personalPlanning", isDirectory: true)
            .appendingPathComponent(fileName)
        self.fileManager = fileManager
        self.allowsAccess = allowsAccess
    }

    func load() throws -> Data? {
        guard allowsAccess() else { throw MovieNightReminderPersistenceError.unavailable }
        do { return try Data(contentsOf: fileURL) }
        catch let error as NSError where error.domain == NSCocoaErrorDomain
            && error.code == NSFileReadNoSuchFileError { return nil }
    }

    func save(_ data: Data) throws {
        guard allowsAccess() else { throw MovieNightReminderPersistenceError.unavailable }
        try fileManager.createDirectory(at: fileURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        try data.write(to: fileURL, options: .atomic)
    }
}

@MainActor
final class MovieNightReminderMemoryPersistence: MovieNightReminderPersistence {
    private var data: Data?
    func load() throws -> Data? { data }
    func save(_ data: Data) throws { self.data = data }
}
