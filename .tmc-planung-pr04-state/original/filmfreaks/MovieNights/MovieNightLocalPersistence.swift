//
//  MovieNightLocalPersistence.swift
//  filmfreaks
//
//  Created by Marc Fechner on 13.02.26.
//

import Foundation

/// Very small local persistence layer for P0.
///
/// Stores all movie night data in a single JSON file in Application Support.
actor MovieNightLocalPersistence {

    private static let iso8601WithFractionalSeconds: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter
    }()

    private static let iso8601WithoutFractionalSeconds: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]
        return formatter
    }()

    nonisolated struct Snapshot: Codable, Equatable, Sendable {
        var schemaVersion: Int
        var savedAt: Date

        var eventsByGroup: [String: [MovieNightEvent]]
        var responsesByGroup: [String: [MovieNightResponse]]
        var activityByGroup: [String: [MovieNightActivityEvent]]
        var presetsByGroup: [String: [MovieRoulettePreset]]
        /// Recovery seeds for the existing dirty journal, removed only after a
        /// matching cloud ACK. They are not a second transport queue.
        var pendingCompletionIDs: [String: UUID]
        var planningRecords: [MovieNightPlanningRecord]

        static func empty(schemaVersion: Int = 3) -> Snapshot {
            Snapshot(
                schemaVersion: schemaVersion,
                savedAt: .now,
                eventsByGroup: [:],
                responsesByGroup: [:],
                activityByGroup: [:],
                presetsByGroup: [:]
            )
        }

        init(
            schemaVersion: Int,
            savedAt: Date,
            eventsByGroup: [String: [MovieNightEvent]],
            responsesByGroup: [String: [MovieNightResponse]],
            activityByGroup: [String: [MovieNightActivityEvent]],
            presetsByGroup: [String: [MovieRoulettePreset]],
            pendingCompletionIDs: [String: UUID] = [:],
            planningRecords: [MovieNightPlanningRecord] = []
        ) {
            self.schemaVersion = schemaVersion
            self.savedAt = savedAt
            self.eventsByGroup = eventsByGroup
            self.responsesByGroup = responsesByGroup
            self.activityByGroup = activityByGroup
            self.presetsByGroup = presetsByGroup
            self.pendingCompletionIDs = pendingCompletionIDs
            self.planningRecords = planningRecords
        }

        // Backwards compatibility: Snapshot schema v1 didn't have `activityByGroup`.
        init(from decoder: Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)

            self.schemaVersion = c.contains(.schemaVersion) ? try c.decode(Int.self, forKey: .schemaVersion) : 1
            guard (1...3).contains(schemaVersion) else { throw MovieNightCompletionError.unsupportedVersion }
            self.savedAt = c.contains(.savedAt) ? try c.decode(Date.self, forKey: .savedAt) : .now
            self.eventsByGroup = try c.decode([String: [MovieNightEvent]].self, forKey: .eventsByGroup)
            self.responsesByGroup = try c.decode([String: [MovieNightResponse]].self, forKey: .responsesByGroup)
            self.activityByGroup = try c.decodeIfPresent([String: [MovieNightActivityEvent]].self, forKey: .activityByGroup) ?? [:]
            self.presetsByGroup = try c.decodeIfPresent([String: [MovieRoulettePreset]].self, forKey: .presetsByGroup) ?? [:]
            self.pendingCompletionIDs = try c.decodeIfPresent([String: UUID].self, forKey: .pendingCompletionIDs) ?? [:]
            self.planningRecords = c.contains(.planningRecords)
                ? try c.decode([MovieNightPlanningRecord].self, forKey: .planningRecords) : []
            guard Set(planningRecords.map(\.id)).count == planningRecords.count else { throw MovieNightPlanningError.unreadable }
            for record in planningRecords { try record.validate() }
        }
    }

    let fileURL: URL
    let encoder: JSONEncoder
    let decoder: JSONDecoder
    private let fileManager: FileManager
    let fileAccess: MovieNightFileAccess

    init(fileName: String = "movieNights.json", baseDirectory: URL? = nil,
         fileManager: FileManager = .default, fileAccess: MovieNightFileAccess = .local) {
        self.fileManager = fileManager
        self.fileAccess = fileAccess
        self.fileURL = GroupScopedStorage.movieNightSnapshotURL(
            fileName: fileName,
            baseDirectory: baseDirectory ?? (DataSafetyRuntime.requiresIsolation
                ? DataSafetyRuntime.makeIsolatedRoot(component: "movie-night-persistence") : nil),
            fileManager: fileManager
        )

        let enc = JSONEncoder()
        enc.dateEncodingStrategy = .custom { date, encoder in
            var container = encoder.singleValueContainer()
            try container.encode(date.timeIntervalSince1970)
        }
        enc.outputFormatting = [.prettyPrinted, .sortedKeys]
        self.encoder = enc

        let dec = JSONDecoder()
        dec.dateDecodingStrategy = .custom { decoder in
            let container = try decoder.singleValueContainer()

            if let timestamp = try? container.decode(Double.self) {
                return Date(timeIntervalSince1970: timestamp)
            }

            let rawValue = try container.decode(String.self)

            if let date = MovieNightLocalPersistence.iso8601WithFractionalSeconds.date(from: rawValue) {
                return date
            }

            if let date = MovieNightLocalPersistence.iso8601WithoutFractionalSeconds.date(from: rawValue) {
                return date
            }

            throw DecodingError.dataCorruptedError(
                in: container,
                debugDescription: "Unsupported persisted date value: \(rawValue)"
            )
        }
        self.decoder = dec
    }

    func load() -> Snapshot {
        // Legacy compatibility only. Store startup and completion never use
        // this fallback as a successful read or a confirmation.
        (try? loadConfirmed()) ?? .empty()
    }

    func save(_ snapshot: Snapshot) {
        // Existing API stays best-effort; the new boundary calls throwing APIs.
        try? commitSnapshot(snapshot)
    }

    func deleteLocalFile() {
        do {
            if fileManager.fileExists(atPath: fileURL.path) {
                try fileManager.removeItem(at: fileURL)
            }
        } catch {
            // ignore
        }
    }

    private func ensureDirectoryExists() throws {
        let dir = fileURL.deletingLastPathComponent()
        try fileManager.createDirectory(at: dir, withIntermediateDirectories: true, attributes: nil)
    }

    func fileURLForTesting() -> URL {
        fileURL
    }
}
