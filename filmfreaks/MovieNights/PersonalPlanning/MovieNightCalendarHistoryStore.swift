import Combine
import Foundation

@MainActor
final class MovieNightCalendarHistoryStore: ObservableObject {
    static let shared: MovieNightCalendarHistoryStore = {
        guard DataSafetyRuntime.allowsLiveServices else {
            return MovieNightCalendarHistoryStore(persistence: MovieNightCalendarMemoryHistoryPersistence())
        }
        return MovieNightCalendarHistoryStore(persistence: MovieNightCalendarFileHistoryPersistence(
            rootURL: GroupScopedStorage.applicationSupportRootURL(),
            allowsAccess: { DataSafetyRuntime.allowsLiveServices }
        ))
    }()

    nonisolated private struct Snapshot: Codable {
        let schemaVersion: Int
        let records: [MovieNightCalendarHistoryRecord]
    }

    @Published private(set) var revision: UInt64 = 0
    private let persistence: any MovieNightCalendarHistoryPersistence
    private var records: [MovieNightCalendarHistoryKey: MovieNightCalendarHistoryRecord]?

    init(persistence: any MovieNightCalendarHistoryPersistence) {
        self.persistence = persistence
    }

    func latest(for key: MovieNightCalendarHistoryKey) throws -> MovieNightCalendarHistoryRecord? {
        try loadIfNeeded()
        return records?[key]
    }

    /// Call exclusively for the editor's reported saved result. Persistence
    /// failure cannot undo that external save and must be reported separately.
    func recordSaved(_ record: MovieNightCalendarHistoryRecord) throws {
        try record.validate()
        try loadIfNeeded()
        var next = records ?? [:]
        if let previous = next[record.key], previous.savedAt > record.savedAt { return }
        next[record.key] = record
        let ordered = next.values.sorted {
            if $0.key.groupID != $1.key.groupID { return $0.key.groupID < $1.key.groupID }
            if $0.key.memberID != $1.key.memberID {
                return $0.key.memberID.uuidString < $1.key.memberID.uuidString
            }
            return $0.key.eventID.uuidString < $1.key.eventID.uuidString
        }
        let data = try JSONEncoder().encode(Snapshot(schemaVersion: 1, records: ordered))
        do {
            try persistence.save(data)
            guard try persistence.load() == data else {
                throw MovieNightCalendarHistoryError.verificationFailed
            }
        } catch {
            // A write may have reached local storage before its verification
            // failed. Re-read next time instead of treating the old cache as truth.
            records = nil
            revision &+= 1
            throw error
        }
        records = next
        revision &+= 1
    }

    private func loadIfNeeded() throws {
        guard records == nil else { return }
        guard let data = try persistence.load() else {
            records = [:]
            return
        }
        let snapshot: Snapshot
        do { snapshot = try JSONDecoder().decode(Snapshot.self, from: data) }
        catch { throw MovieNightCalendarHistoryError.unreadable }
        guard snapshot.schemaVersion == 1 else { throw MovieNightCalendarHistoryError.unreadable }
        var loaded: [MovieNightCalendarHistoryKey: MovieNightCalendarHistoryRecord] = [:]
        for record in snapshot.records {
            try record.validate()
            guard loaded[record.key] == nil else { throw MovieNightCalendarHistoryError.unreadable }
            loaded[record.key] = record
        }
        records = loaded
    }
}
