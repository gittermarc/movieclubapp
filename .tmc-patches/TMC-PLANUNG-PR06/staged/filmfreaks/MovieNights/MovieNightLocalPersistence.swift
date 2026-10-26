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
        var pollsByGroup: [String: [MovieNightPoll]]
        var pollBallotsByGroup: [String: [MovieNightPollBallot]]
        var pollRecords: [MovieNightPollRecord]
        var pollBackfillVersions: [String: Int]
        var pollIssues: [MovieNightPollStoredIssue]
        var pollCloudOpaqueRecords: [MovieNightPollCloudOpaqueRecord]
        var pollRemovedKeys: Set<String>
        var pollBallotRemovedKeys: Set<String>
        var pollFinalizations: [MovieNightPollFinalizationRecord]

        static func empty(schemaVersion: Int = 5) -> Snapshot {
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
            planningRecords: [MovieNightPlanningRecord] = [],
            pollsByGroup: [String: [MovieNightPoll]] = [:],
            pollBallotsByGroup: [String: [MovieNightPollBallot]] = [:],
            pollRecords: [MovieNightPollRecord] = [],
            pollBackfillVersions: [String: Int] = [:],
            pollIssues: [MovieNightPollStoredIssue] = [],
            pollCloudOpaqueRecords: [MovieNightPollCloudOpaqueRecord] = [],
            pollRemovedKeys: Set<String> = [],
            pollBallotRemovedKeys: Set<String> = [],
            pollFinalizations: [MovieNightPollFinalizationRecord] = []
        ) {
            self.schemaVersion = schemaVersion
            self.savedAt = savedAt
            self.eventsByGroup = eventsByGroup
            self.responsesByGroup = responsesByGroup
            self.activityByGroup = activityByGroup
            self.presetsByGroup = presetsByGroup
            self.pendingCompletionIDs = pendingCompletionIDs
            self.planningRecords = planningRecords
            self.pollsByGroup = pollsByGroup
            self.pollBallotsByGroup = pollBallotsByGroup
            self.pollRecords = pollRecords
            self.pollBackfillVersions = pollBackfillVersions
            self.pollIssues = pollIssues
            self.pollCloudOpaqueRecords = pollCloudOpaqueRecords
            self.pollRemovedKeys = pollRemovedKeys
            self.pollBallotRemovedKeys = pollBallotRemovedKeys
            self.pollFinalizations = pollFinalizations
        }

        // Backwards compatibility: Snapshot schema v1 didn't have `activityByGroup`.
        init(from decoder: Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)

            self.schemaVersion = c.contains(.schemaVersion) ? try c.decode(Int.self, forKey: .schemaVersion) : 1
            guard (1...5).contains(schemaVersion) else { throw MovieNightCompletionError.unsupportedVersion }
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
            let polls = c.contains(.pollsByGroup)
                ? try c.decode([String: [MovieNightPollStoredItem<MovieNightPoll>]].self, forKey: .pollsByGroup) : [:]
            let ballots = c.contains(.pollBallotsByGroup)
                ? try c.decode([String: [MovieNightPollStoredItem<MovieNightPollBallot>]].self, forKey: .pollBallotsByGroup) : [:]
            let receipts = c.contains(.pollRecords)
                ? try c.decode([MovieNightPollStoredItem<MovieNightPollRecord>].self, forKey: .pollRecords) : []
            self.pollsByGroup = [:]
            self.pollBallotsByGroup = [:]
            self.pollRecords = []
            self.pollIssues = []
            for (group, items) in polls {
                for item in items {
                    if let value = item.value, value.groupId == group,
                       !(pollsByGroup[group] ?? []).contains(where: { $0.id == value.id }) {
                        pollsByGroup[group, default: []].append(value)
                    } else { pollIssues.append(.init(kind: .poll, groupID: group, raw: item.raw)) }
                }
            }
            for (group, items) in ballots {
                for item in items {
                    if let value = item.value, value.groupId == group,
                       !(pollBallotsByGroup[group] ?? []).contains(where: { $0.pollID == value.pollID && $0.memberID == value.memberID }) {
                        pollBallotsByGroup[group, default: []].append(value)
                    } else { pollIssues.append(.init(kind: .ballot, groupID: group, raw: item.raw)) }
                }
            }
            for item in receipts {
                if let value = item.value, (try? value.validate()) != nil,
                   !pollRecords.contains(where: { $0.groupID == value.groupID && $0.id == value.id }) { pollRecords.append(value) }
                else { pollIssues.append(.init(kind: .receipt, groupID: nil, raw: item.raw)) }
            }
            self.pollBackfillVersions = c.contains(.pollBackfillVersions)
                ? try c.decode([String: Int].self, forKey: .pollBackfillVersions) : [:]
            self.pollCloudOpaqueRecords = c.contains(.pollCloudOpaqueRecords)
                ? try c.decode([MovieNightPollCloudOpaqueRecord].self, forKey: .pollCloudOpaqueRecords) : []
            self.pollRemovedKeys = c.contains(.pollRemovedKeys)
                ? try c.decode(Set<String>.self, forKey: .pollRemovedKeys) : []
            self.pollBallotRemovedKeys = c.contains(.pollBallotRemovedKeys)
                ? try c.decode(Set<String>.self, forKey: .pollBallotRemovedKeys) : []
            guard schemaVersion < 5 || c.contains(.pollFinalizations) else { throw MovieNightPollError.unreadable }
            self.pollFinalizations = c.contains(.pollFinalizations)
                ? try c.decode([MovieNightPollFinalizationRecord].self, forKey: .pollFinalizations) : []
            var finalizationKeys: Set<String> = []
            var finalizationOperations: Set<MovieNightPollReceiptIdentity> = []
            for record in pollFinalizations {
                try record.validate()
                let key = MovieNightPollIdentity.pollRecordName(groupID: record.groupID, pollID: record.pollID)
                let operation = MovieNightPollReceiptIdentity(groupID: record.groupID, operationID: record.id)
                if !record.isRetired, !finalizationKeys.insert(key).inserted { throw MovieNightPollError.unreadable }
                guard finalizationOperations.insert(operation).inserted else { throw MovieNightPollError.unreadable }
            }
        }

        enum CodingKeys: String, CodingKey {
            case schemaVersion, savedAt, eventsByGroup, responsesByGroup, activityByGroup, presetsByGroup
            case pendingCompletionIDs, planningRecords, pollsByGroup, pollBallotsByGroup, pollRecords
            case pollBackfillVersions, pollCloudOpaqueRecords
            case pollRemovedKeys, pollBallotRemovedKeys
            case pollFinalizations
        }

        func encode(to encoder: Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            try c.encode(schemaVersion, forKey: .schemaVersion)
            try c.encode(savedAt, forKey: .savedAt)
            try c.encode(eventsByGroup, forKey: .eventsByGroup)
            try c.encode(responsesByGroup, forKey: .responsesByGroup)
            try c.encode(activityByGroup, forKey: .activityByGroup)
            try c.encode(presetsByGroup, forKey: .presetsByGroup)
            try c.encode(pendingCompletionIDs, forKey: .pendingCompletionIDs)
            try c.encode(planningRecords, forKey: .planningRecords)
            var polls = pollsByGroup.mapValues { $0.map { MovieNightPollStoredItem<MovieNightPoll>($0) } }
            var ballots = pollBallotsByGroup.mapValues { $0.map { MovieNightPollStoredItem<MovieNightPollBallot>($0) } }
            var receipts = pollRecords.map { MovieNightPollStoredItem<MovieNightPollRecord>($0) }
            for issue in pollIssues {
                switch issue.kind {
                case .poll:
                    if let group = issue.groupID { polls[group, default: []].append(.init(raw: issue.raw)) }
                case .ballot:
                    if let group = issue.groupID { ballots[group, default: []].append(.init(raw: issue.raw)) }
                case .receipt: receipts.append(.init(raw: issue.raw))
                }
            }
            try c.encode(polls, forKey: .pollsByGroup)
            try c.encode(ballots, forKey: .pollBallotsByGroup)
            try c.encode(receipts, forKey: .pollRecords)
            try c.encode(pollBackfillVersions, forKey: .pollBackfillVersions)
            try c.encode(pollCloudOpaqueRecords, forKey: .pollCloudOpaqueRecords)
            try c.encode(pollRemovedKeys.sorted(), forKey: .pollRemovedKeys)
            try c.encode(pollBallotRemovedKeys.sorted(), forKey: .pollBallotRemovedKeys)
            try c.encode(pollFinalizations, forKey: .pollFinalizations)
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
