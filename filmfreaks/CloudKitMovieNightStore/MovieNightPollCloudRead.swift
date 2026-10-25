import Foundation

/// An incomplete poll capability/read never masquerades as an empty collection.
nonisolated enum MovieNightPollCloudRead: Equatable, Sendable {
    case notRequested
    case complete(MovieNightPollCloudBatch)
    case failed(MovieNightPollCloudProblem)
}

nonisolated struct MovieNightPollCloudProblem: Error, LocalizedError, Equatable, Sendable {
    enum Kind: String, Codable, Sendable { case unavailable, incomplete, invalidContext }
    let kind: Kind
    let message: String
    var errorDescription: String? { message }

    static let unavailable = MovieNightPollCloudProblem(kind: .unavailable,
        message: "Terminabstimmungen sind in dieser Cloudumgebung noch nicht verfügbar.")
}

/// A complete read includes individually quarantined records; their original
/// CloudKit archive is kept instead of silently replacing their data.
nonisolated struct MovieNightPollCloudOpaqueRecord: Codable, Equatable, Sendable {
    let recordType: String
    let recordName: String
    let groupID: String
    let archive: Data
    let message: String
}

nonisolated struct MovieNightPollCloudBatch: Equatable, Sendable {
    var polls: [MovieNightPoll] = []
    var ballots: [MovieNightPollBallot] = []
    var deletedPollIDs: [UUID] = []
    /// Deterministic, collision-safe ballot record names, including the group.
    var deletedBallotIDs: [String] = []
    /// Also clears quarantined records whose damaged IDs cannot be parsed.
    var deletedOpaqueRecordNames: [String] = []
    var opaqueRecords: [MovieNightPollCloudOpaqueRecord] = []
    var isFullSnapshot: Bool = false
}
