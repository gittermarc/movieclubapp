#if DEBUG && targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

/// Sample values from the same stores and the isolated container before opening.
/// Compare at intermediate boundaries as well as after dismissal. A failure reports
/// only the checkpoint and field, never the draft, raw files or rating payload.
@MainActor
struct YearInReviewJourneyState {
    private let checks: [@MainActor (String) throws -> Void]

    init(_ f: AcceptanceJourneyFixture) throws {
        let movies: MovieStore = f.movies
        let users: UserStore = f.users
        let nights: MovieNightStore = f.nights
        let movieQueue = try #require(movies.cloudSyncCoordinator)
        let ratingQueue = try #require(movies.ratingSyncCoordinator)
        let nightQueue = try #require(nights.cloudSyncCoordinator)
        let group = f.group
        var checks: [@MainActor (String) throws -> Void] = []
        @MainActor
        func sample<Value: Equatable>(_ name: String, _ read: @escaping @MainActor () throws -> Value) rethrows {
            let baseline = try read()
            checks.append { step in
                let unchanged = try read() == baseline
                #expect(unchanged, "\(step) · \(name)")
            }
        }

        sample("Aktivierung") { movies.ratingWriteContext }
        sample("Filmrevision") { movies.libraryRevision }
        sample("Gesehen") { movies.movies }
        sample("Backlog") { movies.backlogMovies }
        sample("Mitglieder") { users.users }
        sample("Profil") { users.selectedUser }
        sample("Mitgliedsaktivierung") { users.groupActivationID }
        sample("Filmabende") { nights.events(for: group) }
        sample("Antworten") { nights.responsesByGroup[group] }
        sample("Umfragen") { nights.pollsByGroup[group] }
        sample("Stimmen") { nights.pollBallotsByGroup[group] }
        try sample("Abschlussjournal") { try f.journal.entries() }
        try sample("Filmjournal") { try movies.movieDirtyJournal.entriesStrict(groupId: group) }
        try sample("Bewertungsjournal") { try movies.ratingJournal.entries(groupId: group) }
        try sample("Filmabendjournal") { try f.nightJournal.entriesConfirmed(groupId: group) }
        sample("Koordinatoren") {
            movies.cloudSyncCoordinator === movieQueue && movies.ratingSyncCoordinator === ratingQueue
                && nights.cloudSyncCoordinator === nightQueue
        }
        try sample("Filmwarteschlange") { try movieQueue.pendingEntriesForRefresh(groupId: group) }
        sample("Bewertungswarteschlange") { ratingQueue.pendingEntries(groupId: group) }
        sample("Offene Änderungen") { [movies.pendingCloudChangesCount, movies.pendingRatingChangesCount] }
        sample("Abend sichern") { nightQueue.pendingEventSaves.mapValues(\.token) }
        sample("Abend löschen") { nightQueue.pendingEventDeletes.mapValues(\.token) }
        sample("Antwort sichern") { nightQueue.pendingResponseSaves.mapValues(\.token) }
        sample("Antwort löschen") { nightQueue.pendingResponseDeletes.mapValues(\.token) }
        sample("Umfrage sichern") { nightQueue.pendingPollSaves.mapValues(\.token) }
        sample("Isolierte Einstellungen") {
            NSDictionary(dictionary: f.resources.defaults.persistentDomain(forName: f.resources.suiteName) ?? [:])
        }
        try sample("Dateien samt Entwürfen") { try Self.files(in: f.resources.rootURL) }
        self.checks = checks
    }

    func verify(_ step: String) throws {
        for check in checks { try check(step) }
    }

    private static func files(in root: URL) throws -> [String: Data] {
        let manager = FileManager.default
        var result: [String: Data] = [:]
        for path in try manager.subpathsOfDirectory(atPath: root.path) {
            let url = root.appendingPathComponent(path)
            let info = try url.resourceValues(forKeys: [.isRegularFileKey, .isSymbolicLinkKey])
            try #require(info.isSymbolicLink != true)
            if info.isRegularFile == true { result[path] = try Data(contentsOf: url) }
        }
        return result
    }
}
#endif
