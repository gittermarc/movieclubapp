import Foundation

/// Persistent identity. Activation and visibility belong to the caller.
nonisolated struct MovieFeedbackScope: Hashable, Sendable {
    let groupID: String?
    let memberID: UUID

    init(groupID: String?, memberID: UUID) {
        self.groupID = Self.canonical(groupID)
        self.memberID = memberID
    }

    static func canonical(_ groupID: String?) -> String? {
        RatingDraftKey.canonicalGroupId(groupID)?.precomposedStringWithCanonicalMapping
    }
}

nonisolated struct MovieFeedbackEntry: Codable, Equatable, Sendable {
    let movieID: Int
    let changeID: UUID
    let title: String?
    let year: Int?

    init(movieID: Int, changeID: UUID, title: String? = nil, year: Int? = nil) {
        self.movieID = movieID
        self.changeID = changeID
        let label = title?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        self.title = label.isEmpty ? nil : String(label.prefix(512))
        self.year = year.flatMap { $0 > 0 && $0 < 10000 ? $0 : nil }
    }
}

nonisolated struct MovieFeedbackSnapshot: Equatable, Sendable {
    let entries: [MovieFeedbackEntry]
    let hiddenIDs: Set<Int>
    let exists: Bool

    init(entries: [MovieFeedbackEntry], exists: Bool) {
        self.entries = entries.sorted { $0.movieID < $1.movieID }
        hiddenIDs = Set(entries.map(\.movieID))
        self.exists = exists
    }
}

nonisolated enum MovieFeedbackError: Error, Equatable, Sendable, LocalizedError {
    case unavailable
    case corrupt
    case unsupportedVersion(Int)
    case identityMismatch
    case invalidEntry
    case unconfirmed
    case retired
    case blocked
    case staleUndo

    var errorDescription: String? {
        switch self {
        case .unavailable: return "Die Ausblendungen sind gerade nicht verfügbar. Versuche es erneut."
        case .corrupt: return "Die gespeicherten Ausblendungen sind beschädigt. Die Datei bleibt erhalten."
        case .unsupportedVersion: return "Diese Version der Ausblendungen kann die App nicht öffnen."
        case .identityMismatch: return "Die Ausblendungen gehören zu einer anderen Gruppe oder Person."
        case .invalidEntry: return "Dieser Film kann nicht ausgeblendet werden."
        case .unconfirmed: return "Die Änderung konnte nicht bestätigt werden. Lade die Liste erneut."
        case .retired: return "Die Gruppe oder das Profil hat sich geändert."
        case .blocked: return "Für diese Gruppe sind die persönlichen Ausblendungen gesperrt."
        case .staleUndo: return "Diese Ausblendung ist nicht mehr aktuell."
        }
    }
}
