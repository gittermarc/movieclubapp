import Foundation

/// Immutable fact, independent of the proposal/response status. Dates in this
/// payload always use Unix seconds, including inside the legacy dirty journal.
nonisolated struct MovieNightCompletion: Codable, Hashable, Sendable {
    let schemaVersion: Int
    let completionID: UUID
    let eventID: UUID
    let groupID: String
    private let completedAtSeconds: Double
    let actorUserID: UUID
    private let watchedDateSeconds: Double
    let actualMovie: MovieNightMovieRef?
    let location: String?

    var completedAt: Date { Date(timeIntervalSince1970: completedAtSeconds) }
    var watchedDate: Date { Date(timeIntervalSince1970: watchedDateSeconds) }

    var storageKey: String { Self.storageKey(eventID: eventID, groupID: groupID) }
    static func storageKey(eventID: UUID, groupID: String) -> String { groupID + "/" + eventID.uuidString }

    init(completionID: UUID = UUID(), eventID: UUID, groupID: String,
         completedAt: Date, actorUserID: UUID, watchedDate: Date,
         actualMovie: MovieNightMovieRef? = nil, location: String? = nil) {
        schemaVersion = 1
        self.completionID = completionID
        self.eventID = eventID
        self.groupID = groupID
        self.completedAtSeconds = completedAt.timeIntervalSince1970
        self.actorUserID = actorUserID
        self.watchedDateSeconds = watchedDate.timeIntervalSince1970
        self.actualMovie = actualMovie
        self.location = location
    }

    private enum CodingKeys: String, CodingKey {
        case schemaVersion, completionID, eventID, groupID, completedAt
        case actorUserID, watchedDate, actualMovie, location
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        schemaVersion = try c.decode(Int.self, forKey: .schemaVersion)
        guard schemaVersion == 1 else { throw MovieNightCompletionError.unsupportedVersion }
        completionID = try c.decode(UUID.self, forKey: .completionID)
        eventID = try c.decode(UUID.self, forKey: .eventID)
        groupID = try c.decode(String.self, forKey: .groupID)
        actorUserID = try c.decode(UUID.self, forKey: .actorUserID)
        completedAtSeconds = try c.decode(Double.self, forKey: .completedAt)
        watchedDateSeconds = try c.decode(Double.self, forKey: .watchedDate)
        actualMovie = try c.decodeIfPresent(MovieNightMovieRef.self, forKey: .actualMovie)
        location = try c.decodeIfPresent(String.self, forKey: .location)
        try validate(eventID: eventID, groupID: groupID)
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(schemaVersion, forKey: .schemaVersion)
        try c.encode(completionID, forKey: .completionID)
        try c.encode(eventID, forKey: .eventID)
        try c.encode(groupID, forKey: .groupID)
        try c.encode(actorUserID, forKey: .actorUserID)
        try c.encode(completedAtSeconds, forKey: .completedAt)
        try c.encode(watchedDateSeconds, forKey: .watchedDate)
        try c.encodeIfPresent(actualMovie, forKey: .actualMovie)
        try c.encodeIfPresent(location, forKey: .location)
    }

    func validate(eventID: UUID, groupID: String) throws {
        guard schemaVersion == 1 else { throw MovieNightCompletionError.unsupportedVersion }
        guard self.eventID == eventID, self.groupID == groupID,
              !groupID.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              completedAtSeconds.isFinite,
              watchedDateSeconds.isFinite else {
            throw MovieNightCompletionError.invalidPayload
        }
    }
}

nonisolated enum MovieNightCompletionError: LocalizedError, Equatable {
    case unsupportedVersion, invalidPayload, conflict, eventMissing, superseded
    case persistenceVerification, completionRemovalNotSupported
    case recordVersionChanged
    case persistenceUnavailable(String)

    var errorDescription: String? {
        switch self {
        case .unsupportedVersion: return "Der Abschluss verwendet eine unbekannte Version. Die Originaldaten bleiben erhalten."
        case .invalidPayload: return "Die Abschlussdaten sind nicht lesbar oder gehören zu einem anderen Termin. Sie bleiben gesperrt und erhalten."
        case .conflict: return "Für diesen Filmabend liegt ein anderer Abschluss vor. Es wurde kein Abschluss ersetzt."
        case .eventMissing: return "Der ursprüngliche Filmabend ist nicht mehr verfügbar."
        case .superseded: return "Gruppe, Profil oder Filmabend haben sich geändert. Bitte den Vorgang erneut öffnen."
        case .persistenceVerification: return "Der gespeicherte Abschluss konnte nicht bestätigt werden. Bitte erneut prüfen."
        case .completionRemovalNotSupported: return "Ein vorhandener Abschluss kann hier weder gelöscht noch wieder geöffnet werden."
        case .recordVersionChanged: return "Der Cloudtermin wurde gleichzeitig geändert. Vor dem nächsten Versuch wird seine aktuelle Version geprüft."
        case .persistenceUnavailable(let issue): return "Die lokale Sicherung konnte nicht bestätigt werden: \(issue)"
        }
    }
}
