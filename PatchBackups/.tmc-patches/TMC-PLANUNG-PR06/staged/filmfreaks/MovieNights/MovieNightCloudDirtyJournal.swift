//
//  MovieNightCloudDirtyJournal.swift
//  filmfreaks
//
//  Durable, group-scoped journal for pending MovieNight CloudKit writes.
//

import Foundation

nonisolated enum MovieNightCloudDirtyJournalRecordType: String, Codable, Equatable, Hashable, Sendable {
    case event
    case response
    case activity
    case preset
    case poll
    case pollBallot
}

nonisolated enum MovieNightCloudDirtyJournalOperation: String, Codable, Equatable, Hashable, Sendable {
    case save
    case delete
}

nonisolated struct MovieNightCloudDirtyJournalEntry: Codable, Equatable, Identifiable, Sendable {
    let groupId: String
    let recordType: MovieNightCloudDirtyJournalRecordType
    let recordId: String
    let operation: MovieNightCloudDirtyJournalOperation
    let token: UUID
    let updatedAt: Date
    let event: MovieNightEvent?
    let response: MovieNightResponse?
    let responseEventId: UUID?
    let responseUserId: UUID?
    let activity: MovieNightActivityEvent?
    let preset: MovieRoulettePreset?
    var planningRecords: [MovieNightPlanningRecord]? = nil
    var planningCreation: MovieNightEvent? = nil
    var pollRecords: [MovieNightPollRecord]? = nil
    var finalizationPlan: MovieNightPollFinalizationPlan? = nil

    var id: String { "\(groupId):\(recordType.rawValue):\(recordId)" }
}

final class MovieNightCloudDirtyJournal {
    static let shared = MovieNightCloudDirtyJournal(
        rootURL: GroupScopedStorage.applicationSupportRootURL()
    )

    private let rootURL: URL
    private let fileManager: FileManager
    let encoder: JSONEncoder
    let decoder: JSONDecoder
    private let fileAccess: MovieNightFileAccess
    private(set) var lastFailure: Error?

    init(rootURL: URL, fileManager: FileManager = .default, fileAccess: MovieNightFileAccess = .local) {
        self.rootURL = rootURL
        self.fileManager = fileManager
        self.fileAccess = fileAccess

        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .deferredToDate
        self.encoder = encoder

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .deferredToDate
        self.decoder = decoder
    }

    func entries(groupId: String) -> [MovieNightCloudDirtyJournalEntry] {
        readEntries(at: journalURL(groupId: groupId))
    }

    func entriesConfirmed(groupId: String) throws -> [MovieNightCloudDirtyJournalEntry] {
        try readEntriesConfirmed(at: journalURL(groupId: groupId))
    }

    func entriesForAllGroupsConfirmed() throws -> [MovieNightCloudDirtyJournalEntry] {
        let groupsURL = rootURL.appendingPathComponent(GroupScopedStorage.groupsFolderName, isDirectory: true)
        let directories: [URL]
        do {
            directories = try fileManager.contentsOfDirectory(at: groupsURL,
                includingPropertiesForKeys: [.isDirectoryKey], options: [.skipsHiddenFiles])
        } catch let error as CocoaError where error.code == .fileReadNoSuchFile { return [] }
        return try directories.filter { try $0.resourceValues(forKeys: [.isDirectoryKey]).isDirectory == true }
            .flatMap { try readEntriesConfirmed(at: $0.appendingPathComponent(Self.fileName)) }
            .sorted { $0.updatedAt == $1.updatedAt ? $0.id < $1.id : $0.updatedAt < $1.updatedAt }
    }

    func entriesForAllGroups() -> [MovieNightCloudDirtyJournalEntry] {
        let groupsURL = rootURL.appendingPathComponent(GroupScopedStorage.groupsFolderName, isDirectory: true)
        guard let groupDirectories = try? fileManager.contentsOfDirectory(
            at: groupsURL,
            includingPropertiesForKeys: [.isDirectoryKey],
            options: [.skipsHiddenFiles]
        ) else {
            return []
        }

        let entries = groupDirectories.flatMap { directory -> [MovieNightCloudDirtyJournalEntry] in
            let isDirectory = (try? directory.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) ?? false
            guard isDirectory else { return [] }
            return readEntries(at: directory.appendingPathComponent(Self.fileName))
        }

        return entries.sorted { lhs, rhs in
            if lhs.updatedAt != rhs.updatedAt {
                return lhs.updatedAt < rhs.updatedAt
            }
            return lhs.id < rhs.id
        }
    }

    func groupIdsWithEntries() -> [String] {
        Array(Set(entriesForAllGroups().map(\.groupId))).sorted()
    }

    @discardableResult
    func recordEventSave(
        _ event: MovieNightEvent,
        groupId: String,
        token: UUID = UUID(),
        updatedAt: Date = Date()
    ) -> MovieNightCloudDirtyJournalEntry {
        do { return try recordEventSaveConfirmed(event, groupId: groupId, token: token, updatedAt: updatedAt) }
        catch { lastFailure = error }
        return eventSaveEntry(event, groupId: groupId, token: token, updatedAt: updatedAt)
    }

    @discardableResult
    func recordEventSaveConfirmed(_ event: MovieNightEvent, groupId: String,
                                  token: UUID = UUID(), updatedAt: Date = Date(),
                                  isCreation: Bool = false) throws -> MovieNightCloudDirtyJournalEntry {
        guard event.groupId == groupId else { throw MovieNightCompletionError.invalidPayload }
        var current = try entriesConfirmed(groupId: groupId)
        var event = event
        if let existing = current.first(where: { $0.recordType == .event && $0.recordId == event.id.uuidString })?.event {
            if existing.planningPayload != nil || existing.schedulingPayload != nil {
                var lhs = existing
                var rhs = event
                lhs.completionPayload = nil
                rhs.completionPayload = nil
                guard try MovieNightEventChange.matches(lhs, rhs) else { throw MovieNightPlanningError.conflict }
            }
            event = try MovieNightCompletionMerge.preserving(existing, in: event)
        }
        var entry = eventSaveEntry(event, groupId: groupId, token: token, updatedAt: updatedAt)
        if let previous = current.first(where: { $0.recordType == .event && $0.recordId == event.id.uuidString }) {
            entry.planningRecords = previous.planningRecords
            entry.planningCreation = previous.planningCreation
            entry.finalizationPlan = previous.finalizationPlan
        }
        if isCreation { entry.planningCreation = event }
        current.removeAll { $0.recordType == .event && $0.recordId == event.id.uuidString }
        current.append(entry)
        try writeConfirmed(current, groupId: groupId)
        lastFailure = nil
        return entry
    }

    func eventSaveEntry(_ event: MovieNightEvent, groupId: String, token: UUID,
                                updatedAt: Date) -> MovieNightCloudDirtyJournalEntry {
        let entry = MovieNightCloudDirtyJournalEntry(
            groupId: groupId,
            recordType: .event,
            recordId: event.id.uuidString,
            operation: .save,
            token: token,
            updatedAt: updatedAt,
            event: event,
            response: nil,
            responseEventId: nil,
            responseUserId: nil,
            activity: nil,
            preset: nil
        )
        return entry
    }

    @discardableResult
    func recordEventDelete(
        eventId: UUID,
        groupId: String,
        token: UUID = UUID(),
        updatedAt: Date = Date()
    ) -> MovieNightCloudDirtyJournalEntry {
        let entry = deleteEntry(
            groupId: groupId,
            recordType: .event,
            recordId: eventId.uuidString,
            token: token,
            updatedAt: updatedAt
        )
        upsert(entry, groupId: groupId)
        return entry
    }

    @discardableResult
    func recordResponseSave(
        _ response: MovieNightResponse,
        groupId: String,
        token: UUID = UUID(),
        updatedAt: Date = Date()
    ) -> MovieNightCloudDirtyJournalEntry {
        let entry = MovieNightCloudDirtyJournalEntry(
            groupId: groupId,
            recordType: .response,
            recordId: response.id,
            operation: .save,
            token: token,
            updatedAt: updatedAt,
            event: nil,
            response: response,
            responseEventId: response.eventId,
            responseUserId: response.userId,
            activity: nil,
            preset: nil
        )
        upsert(entry, groupId: groupId)
        return entry
    }

    @discardableResult
    func recordResponseDelete(
        eventId: UUID,
        userId: UUID,
        groupId: String,
        token: UUID = UUID(),
        updatedAt: Date = Date()
    ) -> MovieNightCloudDirtyJournalEntry {
        let entry = MovieNightCloudDirtyJournalEntry(
            groupId: groupId,
            recordType: .response,
            recordId: Self.responseRecordId(eventId: eventId, userId: userId),
            operation: .delete,
            token: token,
            updatedAt: updatedAt,
            event: nil,
            response: nil,
            responseEventId: eventId,
            responseUserId: userId,
            activity: nil,
            preset: nil
        )
        upsert(entry, groupId: groupId)
        return entry
    }

    @discardableResult
    func recordActivitySave(
        _ activity: MovieNightActivityEvent,
        groupId: String,
        token: UUID = UUID(),
        updatedAt: Date = Date()
    ) -> MovieNightCloudDirtyJournalEntry {
        let entry = MovieNightCloudDirtyJournalEntry(
            groupId: groupId,
            recordType: .activity,
            recordId: activity.id.uuidString,
            operation: .save,
            token: token,
            updatedAt: updatedAt,
            event: nil,
            response: nil,
            responseEventId: nil,
            responseUserId: nil,
            activity: activity,
            preset: nil
        )
        upsert(entry, groupId: groupId)
        return entry
    }

    @discardableResult
    func recordActivityDelete(
        activityId: UUID,
        groupId: String,
        token: UUID = UUID(),
        updatedAt: Date = Date()
    ) -> MovieNightCloudDirtyJournalEntry {
        let entry = deleteEntry(
            groupId: groupId,
            recordType: .activity,
            recordId: activityId.uuidString,
            token: token,
            updatedAt: updatedAt
        )
        upsert(entry, groupId: groupId)
        return entry
    }

    @discardableResult
    func recordPresetSave(
        _ preset: MovieRoulettePreset,
        groupId: String,
        token: UUID = UUID(),
        updatedAt: Date = Date()
    ) -> MovieNightCloudDirtyJournalEntry {
        let entry = MovieNightCloudDirtyJournalEntry(
            groupId: groupId,
            recordType: .preset,
            recordId: preset.id.uuidString,
            operation: .save,
            token: token,
            updatedAt: updatedAt,
            event: nil,
            response: nil,
            responseEventId: nil,
            responseUserId: nil,
            activity: nil,
            preset: preset
        )
        upsert(entry, groupId: groupId)
        return entry
    }

    @discardableResult
    func recordPresetDelete(
        presetId: UUID,
        groupId: String,
        token: UUID = UUID(),
        updatedAt: Date = Date()
    ) -> MovieNightCloudDirtyJournalEntry {
        let entry = deleteEntry(
            groupId: groupId,
            recordType: .preset,
            recordId: presetId.uuidString,
            token: token,
            updatedAt: updatedAt
        )
        upsert(entry, groupId: groupId)
        return entry
    }

    func remove(
        recordType: MovieNightCloudDirtyJournalRecordType,
        recordId: String,
        matchingToken token: UUID,
        groupId: String
    ) {
        do { try removeConfirmed(recordType: recordType, recordId: recordId, matchingToken: token, groupId: groupId) }
        catch { lastFailure = error }
    }

    func removeConfirmed(recordType: MovieNightCloudDirtyJournalRecordType, recordId: String,
                         matchingToken token: UUID, groupId: String) throws {
        let current = try entriesConfirmed(groupId: groupId)
        let filtered = current.filter {
            !($0.recordType == recordType && $0.recordId == recordId && $0.token == token)
        }
        guard current != filtered else { return }
        try writeConfirmed(filtered, groupId: groupId)
    }

    func removeAll(groupId: String) {
        write([], groupId: groupId)
    }

    static func responseRecordId(eventId: UUID, userId: UUID) -> String {
        "\(eventId.uuidString)_\(userId.uuidString)"
    }
}

extension MovieNightCloudDirtyJournal {
    static let fileName = "movie_night_cloud_dirty_journal.json"

    func journalURL(groupId: String) -> URL {
        GroupScopedStorage.movieNightCloudDirtyJournalURL(root: rootURL, groupId: groupId)
    }

    func deleteEntry(
        groupId: String,
        recordType: MovieNightCloudDirtyJournalRecordType,
        recordId: String,
        token: UUID,
        updatedAt: Date
    ) -> MovieNightCloudDirtyJournalEntry {
        MovieNightCloudDirtyJournalEntry(
            groupId: groupId,
            recordType: recordType,
            recordId: recordId,
            operation: .delete,
            token: token,
            updatedAt: updatedAt,
            event: nil,
            response: nil,
            responseEventId: nil,
            responseUserId: nil,
            activity: nil,
            preset: nil
        )
    }

    func upsert(_ entry: MovieNightCloudDirtyJournalEntry, groupId: String) {
        do {
            var current = try entriesConfirmed(groupId: groupId)
            if entry.recordType == .event, entry.operation == .delete,
               current.contains(where: { $0.recordType == .event && $0.recordId == entry.recordId && $0.event?.completionPayload != nil }) {
                throw MovieNightCompletionError.completionRemovalNotSupported
            }
            current.removeAll { $0.recordType == entry.recordType && $0.recordId == entry.recordId }
            current.append(entry)
            try writeConfirmed(current.sorted { $0.updatedAt < $1.updatedAt }, groupId: groupId)
            lastFailure = nil
        } catch { lastFailure = error }
    }

    func readEntries(at url: URL) -> [MovieNightCloudDirtyJournalEntry] {
        do { return try readEntriesConfirmed(at: url) }
        catch { lastFailure = error; return [] }
    }

    func readEntriesConfirmed(at url: URL) throws -> [MovieNightCloudDirtyJournalEntry] {
        guard let data = try fileAccess.read(url) else { return [] }
        let entries = try decoder.decode([MovieNightCloudDirtyJournalEntry].self, from: data)
        let pollEntries = entries.filter { $0.recordType == .poll || $0.recordType == .pollBallot }
        guard Set(pollEntries.map(\.id)).count == pollEntries.count else { throw MovieNightPollError.unreadable }
        for entry in entries {
            for record in entry.planningRecords ?? [] { try record.validate() }
        }
        return entries.sorted {
            $0.updatedAt == $1.updatedAt ? $0.id < $1.id : $0.updatedAt < $1.updatedAt
        }
    }

    func write(_ entries: [MovieNightCloudDirtyJournalEntry], groupId: String) {
        do { try writeConfirmed(entries, groupId: groupId); lastFailure = nil }
        catch { lastFailure = error }
    }

    func writeConfirmed(_ entries: [MovieNightCloudDirtyJournalEntry], groupId: String) throws {
        let url = journalURL(groupId: groupId)
        let data = try encoder.encode(entries)
        try fileAccess.write(data, url)
        guard try fileAccess.read(url) == data else { throw MovieNightCompletionError.persistenceVerification }
    }
}
