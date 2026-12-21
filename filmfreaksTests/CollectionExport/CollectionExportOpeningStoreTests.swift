#if targetEnvironment(simulator)
import Combine
import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct CollectionExportOpeningStoreTests {
    private typealias Club = YearInReviewHistory
    private typealias Fixture = CollectionExportRevocation

    @Test func returningToTheSameGroupAndMemberCannotResumeAnOldRequest() async throws {
        try await Fixture.check { test in
            let stores = test.stores
            let context = stores.movies.ratingWriteContext
            let activation = stores.users.groupActivationID
            stores.movies.activateGroup(id: "group-b", name: nil, refresh: false)
            stores.users.activate(context: stores.movies.ratingWriteContext)
            stores.movies.activateGroup(id: Club.group, name: nil, refresh: false)
            stores.publish(watched: Club.watched, backlog: CollectionExportHistory.backlog)
            stores.users.selectedUser = Club.a
            #expect(stores.movies.currentGroupId == context.groupId)
            #expect(stores.movies.ratingWriteContext != context)
            #expect(stores.users.groupActivationID != activation)
            #expect(stores.denial == nil)
        }
    }

    @Test func switchingProfilesAndBackWithoutAViewUpdateClearsClubConsent() async throws {
        try await Fixture.check { test in
            let users = test.stores.users
            let revision = test.stores.movies.libraryRevision
            users.selectedUser = Club.b
            users.selectedUser = Club.a
            #expect(test.stores.movies.libraryRevision == revision)
        }
    }

    @Test func losingTheSelectedMemberAndRestoringTheRosterRequiresNewConsent() async throws {
        try await Fixture.check { test in
            let users = test.stores.users
            let revision = test.stores.movies.libraryRevision
            users.isApplyingCloudUpdate = true
            users.users = [Club.b, Club.c]
            users.users = Club.members
            users.isApplyingCloudUpdate = false
            #expect(users.selectedUser == Club.a)
            #expect(test.stores.movies.libraryRevision == revision)
        }
    }

    @Test(arguments: [false, true])
    func correctingOneRatingRevokesAnAlreadyConfirmedFile(backlog: Bool) async throws {
        try await Fixture.check { test in
            let movies = test.stores.movies
            let revision = movies.libraryRevision
            movies.isApplyingCloudUpdate = true
            if backlog {
                movies.backlogMovies[1].ratings[0].comment = "Korrektur"
            } else {
                movies.movies[0].ratings[2].comment = "Korrektur"
            }
            movies.isApplyingCloudUpdate = false
            #expect(movies.libraryRevision != revision)
        }
    }

    enum Interruption: Sendable { case repair, cache, journal, alignment }

    @Test(arguments: [Interruption.repair, .cache, .journal, .alignment])
    func aTransientReadFailureSurvivesItsImmediateRecovery(interruption: Interruption) async throws {
        try await Fixture.check { test in
            let movies = test.stores.movies
            let users = test.stores.users
            let key = movies.groupKey(movies.currentGroupId)
            let source = try test.stores.capture().get()
            switch interruption {
            case .repair:
                movies.isRepairingMovieCache = true
                movies.isRepairingMovieCache = false
            case .cache:
                movies.cacheLoadErrors[key] = "Unlesbar"
                movies.cacheLoadErrors.removeValue(forKey: key)
            case .journal:
                movies.ratingRestoreErrors[key] = "Unlesbar"
                movies.ratingRestoreErrors.removeValue(forKey: key)
            case .alignment:
                users.activeRefreshContext = nil
                users.activeRefreshContext = movies.ratingWriteContext
            }
            // A point-in-time comparison alone cannot observe these interruptions.
            #expect(test.stores.current(source))
        }
    }

    @Test func aReentrantSubscriberCannotUseOrRecaptureTheOldProfileInWillSet() async throws {
        try await Fixture.check { test in
            let revision = test.stores.users.memberStateRevision
            let probe = RevocationProbe()
            let observation = test.opening.objectWillChange.sink { _ in probe.observe(test) }
            defer { observation.cancel() }
            test.stores.users.selectedUser = Club.b
            #expect(probe.revision == revision)
            #expect(test.stores.users.memberStateRevision != revision)
        }
    }
}

@MainActor
private final class RevocationProbe {
    var revision: UInt64?

    func observe(_ test: CollectionExportRevocation) {
        guard revision == nil else { return }
        revision = test.stores.users.memberStateRevision
        let opening = test.opening
        #expect(opening.file(generation: test.token) == nil)
        #expect(opening.generation != test.token)
        opening.reset(generation: opening.generation)
        opening.prepare(generation: opening.generation)
        #expect(opening.state == .unavailable)
        #expect(opening.task == nil)
    }
}
#endif
