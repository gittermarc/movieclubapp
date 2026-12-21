#if DEBUG && targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

/// Every baseline is a value snapshot. Test diagnostics retain no payloads.
@MainActor
final class CollectionExportPersistenceState {
    private var checks: [@MainActor (String) -> Void] = []

    init(_ rig: CollectionExportPersistenceFixture) throws {
        let f = rig.f
        let movies: MovieStore = f.movies
        let users: UserStore = f.users
        let nights: MovieNightStore = f.nights
        let resources = f.resources
        sample("Stores") { f.movies === movies && f.users === users && f.nights === nights }
        sample("Aktivierung") { movies.ratingWriteContext }
        sample("Filmrevision") { movies.libraryRevision }
        sample("Bestandsrevision") { movies.moviePresenceMergeState.revision }
        sample("Bewertungsrevision") { movies.ratingMergeState.revision }
        sample("Gesehen") { movies.movies }
        sample("Backlog") { movies.backlogMovies }
        sample("Filmrefresh") { movies.cloudRefreshRuntimeID }
        sample("Cachefehler") { movies.cacheLoadErrors }
        sample("Wiederherstellungsfehler") { movies.ratingRestoreErrors }
        sample("Schreibfehler") { movies.ratingOperationErrors }
        sample("Synchronisierungsfehler") { movies.lastRatingSyncError }
        sample("Mitglieder") { users.users }
        sample("Profil") { users.selectedUser }
        sample("Mitgliedsaktivierung") { users.groupActivationID }
        sample("Mitgliedsrevision") { users.memberStateRevision }
        sample("Mitgliederrefresh") { users.refreshSessionID }
        sample("Gruppenprüfung") { rig.groups.discovery }
        sample("Kontoprüfungen") { rig.reader.accountsEntered.value }
        sample("Zonenabfragen") { rig.reader.requestedScopes }
        sample("Gruppenabfragen") { rig.reader.requestedRoots }
        sample("Filmabendaktivierung") { nights.activationRevision }
        sample("Filmabende") { nights.eventsByGroup }
        sample("Antworten") { nights.responsesByGroup }
        sample("Aktivitäten") { nights.activityByGroup }
        sample("Umfragen") { nights.pollsByGroup }
        sample("Stimmen") { nights.pollBallotsByGroup }
        sample("Entwürfe") { rig.drafts.drafts }
        sample("Entwurfskatalog") { rig.drafts.catalogRevision }
        sample("Entwurfsfehler") { rig.drafts.errors }
        sample("Entwurfslesestände") { rig.drafts.readVersions }
        sample("Einstellungen") {
            NSDictionary(dictionary: resources.defaults.persistentDomain(forName: resources.suiteName) ?? [:])
        }
        try sample("Dateibestand") { try Self.files(in: resources.rootURL) }
        try sampleQueues(rig)
        sampleDependencies(rig)
    }

    func sample<Value: Equatable>(
        _ field: String, _ read: @escaping @MainActor () throws -> Value
    ) rethrows {
        let baseline = try read()
        checks.append { step in
            do {
                let unchanged = try read() == baseline
                #expect(unchanged, "\(step) · \(field)")
            } catch {
                Issue.record("\(step) · \(field)")
            }
        }
    }

    func verify(_ step: String) {
        for check in checks { check(step) }
    }

    private struct Entry: Equatable {
        let bytes: Data?
        let modified: Date?
        let inode: UInt64?
    }

    private enum FileError: Error { case unexpectedEntry }

    private static func files(in root: URL) throws -> [String: Entry] {
        let manager = FileManager.default
        var entries: [String: Entry] = [:]
        for path in try manager.subpathsOfDirectory(atPath: root.path) {
            let url = root.appendingPathComponent(path)
            let info = try manager.attributesOfItem(atPath: url.path)
            let type = info[.type] as? FileAttributeType
            guard type == .typeDirectory || type == .typeRegular else { throw FileError.unexpectedEntry }
            entries[path] = Entry(bytes: type == .typeRegular ? try Data(contentsOf: url) : nil,
                                  modified: info[.modificationDate] as? Date,
                                  inode: (info[.systemFileNumber] as? NSNumber)?.uint64Value)
        }
        return entries
    }
}
#endif
