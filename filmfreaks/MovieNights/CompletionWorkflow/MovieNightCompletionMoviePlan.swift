import CryptoKit
import Foundation

/// Only identities and revision fingerprints are retained. This is not a second
/// movie collection and cannot reconstruct a movie whose source has disappeared.
nonisolated struct MovieNightCompletionMoviePlan: Codable, Equatable, Sendable {
    nonisolated enum Kind: String, Codable, Sendable { case none, link, transfer }
    let kind: Kind
    let movieID: UUID?
    let sourceFingerprint: String?
    let watchedFingerprint: String?
    let sourceJournalToken: UUID?

    static let withoutMovie = Self(kind: .none, movieID: nil, sourceFingerprint: nil,
        watchedFingerprint: nil, sourceJournalToken: nil)

    static func fingerprint(_ movie: Movie) throws -> String {
        var metadata = movie
        // Ratings have their own revisions, cache checkpoints and ACK protocol.
        metadata.ratings = []
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        encoder.dateEncodingStrategy = .deferredToDate
        return SHA256.hash(data: try encoder.encode(metadata)).map { String(format: "%02x", $0) }.joined()
    }
}

nonisolated enum MovieNightCompletionWorkflowError: LocalizedError, Equatable {
    case unavailable, sourceMissing, sourceChanged, duplicateIdentity, eventChanged
    case notStarted, cancelled, journalInvalid, verification, checkpointInterrupted

    var errorDescription: String? {
        switch self {
        case .unavailable: return "Gruppe, Profil oder Schreibberechtigung sind nicht mehr gültig. Bitte erneut öffnen."
        case .sourceMissing: return "Der gewählte Film ist nicht mehr in dieser Gruppe vorhanden. Bitte neu wählen oder ausdrücklich ohne Film abschließen."
        case .sourceChanged: return "Der Film oder seine Listenzuordnung wurde inzwischen geändert. Der ursprüngliche Auftrag bleibt zur Prüfung erhalten."
        case .duplicateIdentity: return "Es gibt mehrere passende Filmidentitäten. Bitte den bereits gesehenen Film ausdrücklich wählen; es wurde nichts zusammengeführt."
        case .eventChanged: return "Der Filmabend wurde inzwischen geändert oder anders abgeschlossen. Der ursprüngliche Auftrag bleibt zur Prüfung erhalten."
        case .notStarted: return "Ein zukünftiger Filmabend kann noch nicht abgeschlossen werden."
        case .cancelled: return "Ein abgesagter Filmabend kann nicht abgeschlossen werden."
        case .journalInvalid: return "Das lokale Ablaufjournal ist nicht lesbar oder enthält widersprüchliche Aufträge. Die Originaldaten bleiben erhalten."
        case .verification: return "Die lokale Speicherung konnte nicht vollständig bestätigt werden. Der Auftrag kann erneut geprüft werden."
        case .checkpointInterrupted: return "Die Sicherung eines offenen Bewertungsentwurfs wurde unterbrochen. Bitte den ursprünglichen Editor sichern und erneut versuchen."
        }
    }
}
