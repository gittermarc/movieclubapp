#if DEBUG && targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

@MainActor
extension CollectionExportPersistenceState {
    func sampleQueues(_ rig: CollectionExportPersistenceFixture) throws {
        let f = rig.f
        let movies: MovieStore = f.movies
        let users: UserStore = f.users
        let nights: MovieNightStore = f.nights
        let movieQueue = try #require(movies.cloudSyncCoordinator)
        let ratingQueue = try #require(movies.ratingSyncCoordinator)
        let nightQueue = try #require(nights.cloudSyncCoordinator)
        let group = f.group
        sample("Koordinatoren") {
            movies.cloudSyncCoordinator === movieQueue && movies.ratingSyncCoordinator === ratingQueue
                && nights.cloudSyncCoordinator === nightQueue
        }

        // entriesStrict and pendingEntriesForRefresh can clear live journal errors.
        // Observe the journal bytes and the in-memory tokens independently.
        let url = GroupScopedStorage.movieCloudDirtyJournalURL(root: f.resources.rootURL, groupId: group)
        try sample("Filmjournal") { try Data(contentsOf: url) }
        sample("Filmjournalfehler") { movies.movieDirtyJournal.lastError(groupId: group) }
        sample("Filmwarteschlange") { movieQueue.pendingTokensForTesting(groupId: group) }
        try sample("Abschlussjournal") { try f.journal.entries() }
        try sample("Filmabendjournal") { try f.nightJournal.entriesConfirmed(groupId: group) }
        try sample("Bewertungsjournal") { try movies.ratingJournal.entries(groupId: group) }
        sample("Bewertungswarteschlange") { ratingQueue.pendingEntries(groupId: group) }
        sample("Ausstehende Filme und Bewertungen") { movies.pendingCloudChangesCount }
        sample("Ausstehende Bewertungen") { movies.pendingRatingChangesCount }
        sample("Ausstehende Mitglieder") { users.pendingCloudChangesCount }
        sample("Ausstehende Filmabende") { nights.pendingCloudChangesByGroup }
        sample("Filmabendwarteschlange") { f.nightProbe.pending }
        sample("Filmabendfehler") { f.nightProbe.failed }
        sample("Abend sichern") { nightQueue.pendingEventSaves.mapValues(\.token) }
        sample("Abend löschen") { nightQueue.pendingEventDeletes.mapValues(\.token) }
        sample("Antwort sichern") { nightQueue.pendingResponseSaves.mapValues(\.token) }
        sample("Antwort löschen") { nightQueue.pendingResponseDeletes.mapValues(\.token) }
        sample("Umfrage sichern") { nightQueue.pendingPollSaves.mapValues(\.token) }
        sample("Filmtransport") { f.movieTransport.batches.count }
        sample("Filmabendtransport") { f.nightTransport.batches }
        sample("Bewertungstransport") { rig.transport.sent }
    }

    func sampleDependencies(_ rig: CollectionExportPersistenceFixture) {
        let f = rig.f
        let movies: MovieStore = f.movies
        let users: UserStore = f.users
        let context = movies.ratingWriteContext
        let activation = users.groupActivationID
        let calendar = YearInReviewCalendar(now: f.now, timeZone: .gmt, locale: Locale(identifier: "de_DE"))
        sample("Filmdetailsperre") { movies.ratingEligibility(for: f.backlog.id) }
        sample("Fehlende Bewertungen") { f.homeSnapshot().missingRatingMovieIDs }
        sample("Filmabendhinweis") { f.homeSnapshot().nextMovieNight }
        sample("Jahresziel") { f.homeSnapshot().yearlyGoal }
        sample("Empfehlungsgrundlage") {
            MovieTasteSource.capture(movies: movies, users: users, expected: context,
                                      memberActivationID: activation)?.input()
        }
        sample("Jahresrückblick") {
            YearInReviewSource.capture(movies: movies, users: users, expected: context,
                                        memberActivationID: activation)?.index(calendar: calendar)
        }
        sample("Metadaten") { rig.source.details }
        sample("Suchseiten") { rig.source.pages }
        sample("Empfehlungsaufrufe") { rig.source.plans }
    }
}
#endif
