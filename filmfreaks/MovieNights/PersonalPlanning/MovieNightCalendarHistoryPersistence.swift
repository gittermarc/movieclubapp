import Foundation

@MainActor
protocol MovieNightCalendarHistoryPersistence: AnyObject {
    func load() throws -> Data?
    func save(_ data: Data) throws
}

/// One small atomic local file, independent of MovieNight snapshots and queues.
/// Constructing this adapter only computes a path; reads never create folders.
@MainActor
final class MovieNightCalendarFileHistoryPersistence: MovieNightCalendarHistoryPersistence {
    let fileURL: URL
    private let fileManager: FileManager
    private let allowsAccess: @MainActor () -> Bool

    init(rootURL: URL, fileManager: FileManager = .default,
         allowsAccess: @escaping @MainActor () -> Bool = { true }) {
        fileURL = rootURL.appendingPathComponent("personalPlanning", isDirectory: true)
            .appendingPathComponent("calendarHistory-v1.json")
        self.fileManager = fileManager
        self.allowsAccess = allowsAccess
    }

    func load() throws -> Data? {
        guard allowsAccess() else { throw MovieNightCalendarHistoryError.unavailable }
        do { return try Data(contentsOf: fileURL) }
        catch let error as NSError where error.domain == NSCocoaErrorDomain
            && error.code == NSFileReadNoSuchFileError { return nil }
    }

    func save(_ data: Data) throws {
        guard allowsAccess() else { throw MovieNightCalendarHistoryError.unavailable }
        try fileManager.createDirectory(at: fileURL.deletingLastPathComponent(),
                                        withIntermediateDirectories: true)
        try data.write(to: fileURL, options: .atomic)
    }
}

/// Resource-free storage for injected hosts and isolated shared construction.
@MainActor
final class MovieNightCalendarMemoryHistoryPersistence: MovieNightCalendarHistoryPersistence {
    private var data: Data?
    func load() throws -> Data? { data }
    func save(_ data: Data) throws { self.data = data }
}
