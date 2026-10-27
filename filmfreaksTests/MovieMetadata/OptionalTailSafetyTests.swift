import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct OptionalTailSafetyTests {
    @Test(arguments: ["group", "runtime", "routing", "repair", "permission"])
    func originalRightsCannotSurviveContextRoundTrips(boundary: String) async throws {
        let fixture = try OptionalTailFixture()
        defer { fixture.cleanup() }
        let originalContext = fixture.store.ratingWriteContext
        let task = Task { await fixture.store.migrateCastDataIfNeeded() }
        try await dataSafetyEventually("Credits did not reach the held transport") { fixture.probe.requests.count == 1 }
        switch boundary {
        case "group":
            fixture.store.activateGroup(id: "tail-b", name: "B", refresh: false)
            fixture.store.activateGroup(id: "tail-a", name: "A", refresh: false)
            #expect(fixture.store.ratingWriteContext != originalContext)
        case "runtime":
            fixture.store.invalidateCloudRefreshRuntime()
            #expect(fixture.store.ratingWriteContext == originalContext)
        case "routing":
            GroupContextStore.upsert(GroupContext(id: "tail-a", name: "A", scope: .private,
                zoneName: "group.tail-a", ownerName: "first"), defaults: fixture.resources.defaults,
                notificationCenter: NotificationCenter())
            GroupContextStore.upsert(GroupContext(id: "tail-a", name: "A", scope: .shared,
                zoneName: "group.tail-a", ownerName: "second"), defaults: fixture.resources.defaults,
                notificationCenter: NotificationCenter())
            GroupContextStore.upsert(GroupContext(id: "tail-a", name: "A", scope: .private,
                zoneName: "group.tail-a", ownerName: "first"), defaults: fixture.resources.defaults,
                notificationCenter: NotificationCenter())
        case "repair":
            await fixture.store.prepareMovieCacheRecovery()
            fixture.store.cancelMovieCacheRecovery()
            #expect(!fixture.store.isRepairingMovieCache)
        default:
            fixture.probe.allowed = false
        }
        let before = fixture.store.movies
        fixture.probe.finish(1)
        await task.value
        #expect(fixture.store.movies == before)
        #expect(fixture.store.movies.first?.cast == fixture.original.cast)
    }

    @Test(arguments: ["tmdb", "tmdbRoundTrip", "deleteReinsert", "transfer", "cast", "castRoundTrip"])
    func sourceAndCastChangesRevokeOriginalPatch(change: String) async throws {
        let backlog = change == "transfer"
        let fixture = try OptionalTailFixture(isBacklog: backlog)
        defer { fixture.cleanup() }
        let task = Task { await fixture.store.migrateCastDataIfNeeded() }
        try await dataSafetyEventually("Credits did not start") { fixture.probe.requests.count == 1 }
        var latest = fixture.original
        switch change {
        case "tmdb", "tmdbRoundTrip":
            latest.tmdbId = 99
            fixture.store.movies = [latest]
            if change == "tmdbRoundTrip" { fixture.store.movies = [fixture.original] }
        case "deleteReinsert":
            fixture.store.movies = []
            fixture.store.movies = [fixture.original]
        case "transfer":
            fixture.store.backlogMovies = []
            latest.watchedDate = Date(timeIntervalSince1970: 200)
            fixture.store.movies = [latest]
        default:
            latest.cast = [CastMember(personId: 888, name: "Newer cast")]
            fixture.store.movies = [latest]
            if change == "castRoundTrip" { fixture.store.movies = [fixture.original] }
        }
        let watchedBefore = fixture.store.movies
        let backlogBefore = fixture.store.backlogMovies
        fixture.probe.finish(1)
        await task.value
        #expect(fixture.store.movies == watchedBefore)
        #expect(fixture.store.backlogMovies == backlogBefore)
    }

    @Test func cloudDeletionAndReinsertionAlsoInvalidateAnOldSource() async throws {
        let fixture = try OptionalTailFixture()
        defer { fixture.cleanup() }
        let task = Task { await fixture.store.migrateCastDataIfNeeded() }
        try await dataSafetyEventually("Credits did not start") { fixture.probe.requests.count == 1 }
        fixture.resources.defaults.set(true, forKey: fixture.store.syncKey("hasCloudBaseline", groupId: "tail-a"))
        fixture.loader.entries = []
        #expect(await fixture.store.loadFromCloud() == .succeeded)
        #expect(fixture.store.movies.isEmpty)
        fixture.loader.entries = [CloudMovieEntry(movie: fixture.original, isBacklog: false)]
        #expect(await fixture.store.loadFromCloud() == .succeeded)
        fixture.probe.finish(1)
        await task.value
        #expect(fixture.store.movies == [fixture.original])
        #expect(fixture.loader.commits == 2)
    }

    @Test func patchPreservesTheEntireLatestMovieExceptCast() async throws {
        let fixture = try OptionalTailFixture()
        defer { fixture.cleanup() }
        let task = Task { await fixture.store.migrateCastDataIfNeeded() }
        try await dataSafetyEventually("Credits did not start") { fixture.probe.requests.count == 1 }
        var latest = fixture.original
        latest.title = "Corrected title"
        latest.year = "2000"
        latest.ratings = [Rating(reviewerId: UUID(), reviewerName: "Marc", scores: [.action: 3], comment: "New")]
        latest.watchedDate = Date(timeIntervalSince1970: 321)
        latest.watchedLocation = "Cinema"
        latest.tmdbRating = 8.8
        latest.posterPath = "/new.jpg"
        latest.genres = ["Corrected genre"]
        latest.genreIds = [999]
        latest.keywords = ["Corrected keyword"]
        latest.keywordIds = [998]
        latest.directors = [CastMember(personId: 997, name: "Corrected director")]
        latest.suggestedBy = "Claudia"
        latest.addedAt = Date(timeIntervalSince1970: 123)
        latest.addedById = UUID()
        latest.addedByName = "Marc"
        latest.groupName = "Current group name"
        fixture.store.movies = [latest]
        fixture.probe.finish(1)
        await task.value
        latest.cast = [CastMember(personId: 100, name: "Current actor")]
        #expect(fixture.store.movies == [latest])
    }
}
